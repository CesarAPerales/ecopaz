'use strict';

const { HttpError, badRequest, notFound, forbidden, conflict } = require('../utils/errors');
const v = require('../utils/validators');
const { distanceMeters } = require('../utils/geo');
const rules = require('../config/rules');
const { QUEUE_STATUSES, ASSIGNED_STATUSES, REPORT_STATUSES } = require('../utils/constants');
const { zoneFor } = require('./zoneService');

const CATEGORIES = ['plastico', 'vidrio', 'papel', 'metal', 'organico', 'escombros', 'otros'];
const KG_BY_CATEGORY = { plastico: 8, vidrio: 12, papel: 6, metal: 10, organico: 15, escombros: 40, otros: 5 };
const HOUR = 3600 * 1000;

/**
 * Flujo de un reporte:
 *
 *  pendiente ─claim/assign→ asignado ─start→ en_camino ─resolve→ por_confirmar
 *      ↑                                                        │ review(resuelto) → cerrado
 *      └──────────── reabierto ←──── review(no resuelto) ───────┘   (o cierre automático)
 *
 *  Desde asignado/en_camino: unresolvable → no_resuelto · invalid → invalido · release → cola
 *  El progreso global solo suma cuando el reporte queda CERRADO.
 */
function createReportService(store, { photos, notifications, history, ratings }) {
  const nowIso = () => new Date().toISOString();
  const userById = (id) => store.data.users.find((u) => u.id === id) || null;
  const isStaff = (u) => u.role === 'operador' || u.role === 'admin';
  const ref = (r) => ({ type: 'report', id: r.id });
  const touch = (r) => { r.updatedAt = nowIso(); };

  function find(id) {
    const r = store.data.reports.find((x) => x.id === id);
    if (!r) throw notFound('Reporte no encontrado');
    return r;
  }

  function log(r, actor, action, from, to, note = '', meta = null) {
    history.add({ entity: 'report', entityId: r.id, actor, action, from, to, note, meta });
  }

  /** Versión para mostrar según quién la pide. */
  function present(r, viewer, { withHistory = false } = {}) {
    const staff = isStaff(viewer);
    const out = { ...r };
    const supports = r.supports || [];
    out.supportCount = supports.length;
    out.priority = 1 + supports.length;
    delete out.supports;
    delete out.kgCounted;
    const assignee = r.assigneeId ? userById(r.assigneeId) : null;
    out.assigneeName = assignee ? assignee.name : null;
    if (staff) {
      const reporter = userById(r.userId);
      out.reporterName = reporter ? reporter.name : null;
    }
    const rating = ratings.forEntity('report', r.id);
    if (rating && (staff || viewer.id === r.userId)) out.rating = ratings.present(rating, viewer);
    if (withHistory) out.history = history.present(history.list('report', r.id), viewer);
    return out;
  }

  const byPriority = (a, b) =>
    (b.supports || []).length - (a.supports || []).length || a.createdAt.localeCompare(b.createdAt);

  // ------------------------------------------------------------ Consultas
  function list(query, viewer) {
    let items = [...store.data.reports];
    if (query.status) items = items.filter((r) => r.status === query.status);
    if (query.zone) items = items.filter((r) => r.zone === query.zone);
    if (query.category) items = items.filter((r) => r.category === query.category);
    if (query.assigneeId) items = items.filter((r) => r.assigneeId === query.assigneeId);
    items.sort((a, b) => b.createdAt.localeCompare(a.createdAt));
    return items.map((r) => present(r, viewer));
  }

  function mine(viewer) {
    return store.data.reports
      .filter((r) => r.userId === viewer.id)
      .sort((a, b) => b.createdAt.localeCompare(a.createdAt))
      .map((r) => present(r, viewer));
  }

  function get(id, viewer) {
    const r = find(id);
    if (!isStaff(viewer) && r.userId !== viewer.id) throw forbidden('Este reporte no es tuyo.');
    return present(r, viewer, { withHistory: true });
  }

  // ------------------------------------------------------------- Creación
  function create(body, user) {
    const { lat, lng } = v.requireLaPazLocation(body.lat, body.lng);
    const category = v.requireEnum(body.category || 'otros', 'category', CATEGORIES);
    const description = v.optionalString(body.description, 'description', 500);
    const address = v.optionalString(body.address, 'address', 200);

    if (body.confirmNew !== true) {
      let dup = null;
      let dupDistance = Infinity;
      for (const r of store.data.reports) {
        if (r.category !== category || ['cerrado', 'invalido'].includes(r.status)) continue;
        const d = distanceMeters(lat, lng, r.lat, r.lng);
        if (d <= rules.DUPLICATE_RADIUS_M && d < dupDistance) {
          dup = r;
          dupDistance = d;
        }
      }
      if (dup) {
        throw conflict('Ya existe un reporte abierto muy cerca de ese lugar.', {
          code: 'DUPLICATE',
          reportId: dup.id,
          distanceMeters: Math.round(dupDistance),
          supportCount: (dup.supports || []).length,
        });
      }
    }

    const photoUrl = photos.save(body.photoBase64);
    const report = {
      id: store.nextId('report', 'r'),
      userId: user.id,
      reporterRole: user.role,
      category,
      description,
      lat,
      lng,
      address,
      zone: zoneFor(lat, lng),
      photoUrl,
      status: 'pendiente',
      assigneeId: null,
      assignedAt: null,
      supports: [],
      reopenedCount: 0,
      createdAt: nowIso(),
      updatedAt: nowIso(),
    };
    store.data.reports.push(report);
    log(report, user, 'creado', null, 'pendiente');
    notifications.add(user.id, 'Reporte recibido', `Tu reporte en ${report.zone} fue registrado. ¡Gracias por cuidar La Paz!`, ref(report));
    store.persist();
    return present(report, user);
  }

  /** Otro vecino confirma que el problema existe: sube la prioridad. */
  function support(id, user) {
    const r = find(id);
    if (['cerrado', 'invalido'].includes(r.status)) throw conflict('Este reporte ya no está abierto.');
    if (r.userId === user.id) throw badRequest('Tú ya reportaste esto.');
    r.supports = r.supports || [];
    if (r.supports.includes(user.id)) throw badRequest('Ya apoyaste este reporte.');
    r.supports.push(user.id);
    touch(r);
    log(r, user, 'apoyo', r.status, r.status);
    store.persist();
    return present(r, user);
  }

  // ------------------------------------------------------------ Atención
  function assignTo(r, operator, actor, action, note = '') {
    const from = r.status;
    r.assigneeId = operator.id;
    r.assignedAt = nowIso();
    r.status = 'asignado';
    touch(r);
    log(r, actor, action, from, 'asignado', note, { operatorId: operator.id });
    notifications.add(r.userId, 'Tu reporte fue asignado', `Un operador atenderá tu reporte en ${r.zone}.`, ref(r));
  }

  function mustBeAssignee(r, user) {
    if (r.assigneeId !== user.id) throw forbidden('Este reporte no está asignado a ti.');
  }

  /** El operador toma un reporte de la cola de sus zonas. */
  function claim(id, user) {
    const r = find(id);
    if (!QUEUE_STATUSES.includes(r.status)) throw conflict('Este reporte ya no está disponible.');
    if (!(user.zones || []).includes(r.zone)) throw forbidden('Este reporte no es de tu zona.');
    if (r.userId === user.id) throw forbidden('No puedes atender un reporte que tú mismo creaste.');
    assignTo(r, user, user, 'tomado');
    store.persist();
    return present(r, user, { withHistory: true });
  }

  /** El admin asigna o reasigna un reporte a un operador. */
  function assign(id, body, admin) {
    const r = find(id);
    if (['cerrado', 'invalido', 'por_confirmar'].includes(r.status)) {
      throw conflict('Este reporte ya no se puede asignar.');
    }
    const operator = userById(body.operatorId);
    if (!operator || operator.role !== 'operador' || operator.active === false) {
      throw badRequest('Elige un operador activo.');
    }
    if (r.userId === operator.id) throw badRequest('Ese operador creó el reporte; elige a otro.');
    const note = v.optionalString(body.note, 'note', 300);
    assignTo(r, operator, admin, 'asignado_por_admin', note);
    notifications.add(operator.id, 'Nuevo reporte asignado', `Te asignaron un reporte en ${r.zone}.`, ref(r));
    store.persist();
    return present(r, admin, { withHistory: true });
  }

  function start(id, user) {
    const r = find(id);
    mustBeAssignee(r, user);
    if (r.status !== 'asignado') throw conflict('Este reporte no está en estado "asignado".');
    r.status = 'en_camino';
    touch(r);
    log(r, user, 'en_camino', 'asignado', 'en_camino');
    notifications.add(r.userId, 'El operador va en camino', `Tu reporte en ${r.zone} está siendo atendido.`, ref(r));
    store.persist();
    return present(r, user, { withHistory: true });
  }

  /** Requiere foto de evidencia y estar cerca del lugar. */
  function resolve(id, body, user) {
    const r = find(id);
    mustBeAssignee(r, user);
    if (!ASSIGNED_STATUSES.includes(r.status)) throw conflict('Este reporte no está en atención.');
    const lat = v.requireNumber(body.lat, 'lat');
    const lng = v.requireNumber(body.lng, 'lng');
    if (!body.photoBase64) throw badRequest('Debes adjuntar una foto de cómo quedó el lugar.');

    const d = distanceMeters(lat, lng, r.lat, r.lng);
    if (rules.DISTANCE_CHECK && d > rules.MAX_RESOLVE_DISTANCE_M) {
      throw new HttpError(
        400,
        `Estás a ${Math.round(d)} m del reporte. Debes estar a menos de ${rules.MAX_RESOLVE_DISTANCE_M} m para marcarlo como resuelto.`,
        { code: 'TOO_FAR', distanceMeters: Math.round(d), maxMeters: rules.MAX_RESOLVE_DISTANCE_M }
      );
    }

    r.evidencePhotoUrl = photos.save(body.photoBase64);
    r.resolvedLocation = { lat, lng, distanceMeters: Math.round(d) };
    r.resolvedBy = user.id;
    r.resolvedAt = nowIso();
    const from = r.status;
    r.status = 'por_confirmar';
    touch(r);
    const hours = Math.round(((Date.now() - Date.parse(r.createdAt)) / HOUR) * 10) / 10;
    log(r, user, 'resuelto', from, 'por_confirmar', '', { hours, distanceMeters: Math.round(d) });
    notifications.add(
      r.userId,
      'Tu reporte fue atendido',
      `Confirma si quedó resuelto y califica el servicio. Si no respondes en ${rules.AUTO_CLOSE_HOURS} h se cerrará solo.`,
      ref(r)
    );
    store.persist();
    return present(r, user, { withHistory: true });
  }

  function unresolvable(id, body, user) {
    const r = find(id);
    mustBeAssignee(r, user);
    if (!ASSIGNED_STATUSES.includes(r.status)) throw conflict('Este reporte no está en atención.');
    const reason = v.requireReason(body.reason);
    const from = r.status;
    r.status = 'no_resuelto';
    r.unresolvedReason = reason;
    r.lastAssigneeId = r.assigneeId;
    r.assigneeId = null;
    touch(r);
    log(r, user, 'no_resuelto', from, 'no_resuelto', reason);
    notifications.add(r.userId, 'No se pudo resolver por ahora', 'Un administrador revisará tu reporte y lo reasignará.', ref(r));
    store.persist();
    return present(r, user, { withHistory: true });
  }

  /** Falso, duplicado o sin sentido. Lo marca quien lo atiende o el admin. */
  function invalid(id, body, user) {
    const r = find(id);
    if (['cerrado', 'invalido', 'por_confirmar'].includes(r.status)) throw conflict('Este reporte ya no se puede invalidar.');
    if (user.role !== 'admin') mustBeAssignee(r, user);
    const reason = v.requireReason(body.reason);
    const from = r.status;
    r.status = 'invalido';
    r.invalidReason = reason;
    r.assigneeId = null;
    touch(r);
    log(r, user, 'invalido', from, 'invalido', reason);
    notifications.add(r.userId, 'Tu reporte fue marcado como inválido', `Motivo: ${reason}`, ref(r));
    store.persist();
    return present(r, user, { withHistory: true });
  }

  /** El operador (o el admin) devuelve el reporte a la cola. */
  function release(id, user) {
    const r = find(id);
    if (!ASSIGNED_STATUSES.includes(r.status)) throw conflict('Este reporte no está en atención.');
    if (user.role !== 'admin') mustBeAssignee(r, user);
    const from = r.status;
    r.lastAssigneeId = r.assigneeId;
    r.assigneeId = null;
    r.status = r.reopenedCount > 0 ? 'reabierto' : 'pendiente';
    touch(r);
    log(r, user, 'liberado', from, r.status);
    store.persist();
    return present(r, user, { withHistory: true });
  }

  // -------------------------------------------------- Cierre y calificación
  function closeReport(r, actor, auto) {
    const from = r.status;
    r.status = 'cerrado';
    r.confirmedAt = nowIso();
    r.autoClosed = auto;
    touch(r);
    // El progreso global suma UNA sola vez por reporte, y solo al cerrarse.
    if (!r.kgCounted) {
      const rec = store.data.recycling;
      rec.recycledKg = Math.min(rec.goalKg, rec.recycledKg + (KG_BY_CATEGORY[r.category] || 5));
      r.kgCounted = true;
    }
    log(r, auto ? null : actor, auto ? 'cierre_automatico' : 'confirmado', from, 'cerrado');
  }

  /**
   * El vecino que reportó responde dos cosas distintas:
   *  1) ¿se resolvió? (objetivo)  2) ¿cómo fue el servicio? (estrellas)
   */
  function review(id, body, user) {
    const r = find(id);
    if (r.userId !== user.id) throw forbidden('Solo quien creó el reporte puede confirmarlo.');
    if (r.status !== 'por_confirmar') throw conflict('Este reporte no está esperando tu confirmación.');
    if (r.resolvedBy === user.id) throw forbidden('No puedes confirmar un trabajo hecho por ti mismo.');
    if (typeof body.resolved !== 'boolean') throw badRequest('Indica si el reporte quedó resuelto (true o false).');

    ratings.create({ entityType: 'report', entityId: r.id, rater: user, operatorId: r.resolvedBy, body });

    if (body.resolved) {
      closeReport(r, user, false);
      notifications.add(r.resolvedBy, 'Reporte confirmado', `El vecino confirmó tu trabajo en ${r.zone}. ¡Buen trabajo!`, ref(r));
    } else {
      const from = r.status;
      const operatorId = r.resolvedBy;
      r.status = 'reabierto';
      r.reopenedCount = (r.reopenedCount || 0) + 1;
      r.lastAssigneeId = r.assigneeId || operatorId;
      r.assigneeId = null;
      touch(r);
      log(r, user, 'reabierto', from, 'reabierto', v.optionalString(body.comment, 'comment', 300), { operatorId });
      notifications.add(operatorId, 'Un vecino reportó que no quedó resuelto', `El reporte en ${r.zone} fue reabierto.`, ref(r));
    }
    store.persist();
    return present(r, user, { withHistory: true });
  }

  /** Cierres e inactividad automáticos. Se ejecuta en cada petición autenticada. */
  function sweep() {
    const t = Date.now();
    let changed = false;
    for (const r of store.data.reports) {
      if (r.status === 'por_confirmar' && t - Date.parse(r.resolvedAt) > rules.AUTO_CLOSE_HOURS * HOUR) {
        closeReport(r, null, true);
        notifications.add(r.userId, 'Reporte cerrado', 'Tu reporte se cerró automáticamente al no recibir respuesta.', ref(r));
        changed = true;
      } else if (
        ASSIGNED_STATUSES.includes(r.status) &&
        t - Date.parse(r.updatedAt || r.createdAt) > rules.ASSIGNMENT_TIMEOUT_HOURS * HOUR
      ) {
        const from = r.status;
        const operatorId = r.assigneeId;
        r.lastAssigneeId = operatorId;
        r.assigneeId = null;
        r.status = r.reopenedCount > 0 ? 'reabierto' : 'pendiente';
        touch(r);
        log(r, null, 'liberado_automatico', from, r.status, 'Sin actividad', { operatorId });
        notifications.add(operatorId, 'Reporte devuelto a la cola', `Pasaron ${rules.ASSIGNMENT_TIMEOUT_HOURS} h sin avances en el reporte de ${r.zone}.`, ref(r));
        changed = true;
      }
    }
    if (changed) store.persist();
  }

  return {
    list, mine, get, create, support,
    claim, assign, start, resolve, unresolvable, invalid, release, review,
    sweep, byPriority, present,
    CATEGORIES, STATUSES: REPORT_STATUSES,
  };
}

module.exports = { createReportService, CATEGORIES };
