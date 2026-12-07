'use strict';

const { HttpError, badRequest, notFound, forbidden, conflict } = require('../utils/errors');
const v = require('../utils/validators');
const { distanceMeters } = require('../utils/geo');
const rules = require('../config/rules');
const { MATERIALS } = require('./recyclerService');
const { zoneFor } = require('./zoneService');

/**
 * Flujo de una recolección:
 *   solicitada ─claim (con fecha)/assign→ programada ─complete (foto + cerca)→ completada → calificación
 *   El vecino puede cancelar mientras esté solicitada o programada.
 */
function createPickupService(store, { photos, notifications, history, ratings }) {
  const nowIso = () => new Date().toISOString();
  const userById = (id) => store.data.users.find((u) => u.id === id) || null;
  const isStaff = (u) => u.role === 'operador' || u.role === 'admin';
  const ref = (p) => ({ type: 'pickup', id: p.id });

  function find(id) {
    const p = store.data.pickups.find((x) => x.id === id);
    if (!p) throw notFound('Solicitud no encontrada');
    return p;
  }

  function log(p, actor, action, from, to, note = '', meta = null) {
    history.add({ entity: 'pickup', entityId: p.id, actor, action, from, to, note, meta });
  }

  function present(p, viewer, { withHistory = false } = {}) {
    const staff = isStaff(viewer);
    const out = { ...p };
    const assignee = p.assigneeId ? userById(p.assigneeId) : null;
    out.assigneeName = assignee ? assignee.name : null;
    if (staff) {
      const owner = userById(p.userId);
      out.requesterName = owner ? owner.name : null;
    }
    const rating = ratings.forEntity('pickup', p.id);
    if (rating && (staff || viewer.id === p.userId)) out.rating = ratings.present(rating, viewer);
    if (withHistory) out.history = history.present(history.list('pickup', p.id), viewer);
    return out;
  }

  /** Vecino: las suyas · Operador: las suyas y las disponibles en sus zonas · Admin: todas. */
  function list(viewer) {
    let items = store.data.pickups;
    if (viewer.role === 'vecino') {
      items = items.filter((p) => p.userId === viewer.id);
    } else if (viewer.role === 'operador') {
      items = items.filter(
        (p) => p.assigneeId === viewer.id || (p.status === 'solicitada' && (viewer.zones || []).includes(p.zone))
      );
    }
    return [...items]
      .sort((a, b) => b.createdAt.localeCompare(a.createdAt))
      .map((p) => present(p, viewer));
  }

  function get(id, viewer) {
    const p = find(id);
    if (viewer.role === 'vecino' && p.userId !== viewer.id) throw forbidden('Esta solicitud no es tuya.');
    return present(p, viewer, { withHistory: true });
  }

  function create(body, user) {
    const { lat, lng } = v.requireLaPazLocation(body.lat, body.lng);
    const address = v.requireString(body.address, 'address', { min: 3, max: 200 });
    if (!Array.isArray(body.materials) || body.materials.length === 0) {
      throw badRequest('Selecciona al menos un material.');
    }
    const materials = [...new Set(body.materials)];
    materials.forEach((m) => v.requireEnum(m, 'materials', MATERIALS));
    const notes = v.optionalString(body.notes, 'notes', 300);

    const pickup = {
      id: store.nextId('pickup', 'p'),
      userId: user.id,
      address,
      lat,
      lng,
      zone: zoneFor(lat, lng),
      materials,
      notes,
      status: 'solicitada',
      assigneeId: null,
      scheduledFor: null,
      createdAt: nowIso(),
      updatedAt: nowIso(),
    };
    store.data.pickups.push(pickup);
    log(pickup, user, 'solicitada', null, 'solicitada');
    notifications.add(user.id, 'Recolección solicitada', `Registramos tu solicitud de recolección en ${address}.`, ref(pickup));
    store.persist();
    return present(pickup, user);
  }

  /** Acepta fechas AAAA-MM-DD (de hoy en adelante). */
  function parseDate(value) {
    const text = typeof value === 'string' ? value.trim() : '';
    if (!/^\d{4}-\d{2}-\d{2}$/.test(text) || Number.isNaN(Date.parse(text))) {
      throw badRequest('Indica la fecha de recolección (AAAA-MM-DD).');
    }
    // Se tolera un día de diferencia: el servidor usa UTC y Bolivia está en UTC-4.
    const earliest = new Date(Date.now() - 24 * 3600 * 1000).toISOString().slice(0, 10);
    if (text < earliest) throw badRequest('La fecha no puede ser anterior a hoy.');
    return text;
  }

  function schedule(p, operator, actor, date, action) {
    const from = p.status;
    p.assigneeId = operator.id;
    p.scheduledFor = date;
    p.status = 'programada';
    p.updatedAt = nowIso();
    log(p, actor, action, from, 'programada', date, { operatorId: operator.id });
    notifications.add(p.userId, 'Recolección programada', `El camión pasará por ${p.address} el ${date}.`, ref(p));
  }

  function claim(id, body, user) {
    const p = find(id);
    if (p.status !== 'solicitada') throw conflict('Esta solicitud ya no está disponible.');
    if (!(user.zones || []).includes(p.zone)) throw forbidden('Esta solicitud no es de tu zona.');
    schedule(p, user, user, parseDate(body.scheduledFor), 'tomada');
    store.persist();
    return present(p, user, { withHistory: true });
  }

  function assign(id, body, admin) {
    const p = find(id);
    if (!['solicitada', 'programada'].includes(p.status)) throw conflict('Esta solicitud ya no se puede asignar.');
    const operator = userById(body.operatorId);
    if (!operator || operator.role !== 'operador' || operator.active === false) {
      throw badRequest('Elige un operador activo.');
    }
    schedule(p, operator, admin, parseDate(body.scheduledFor), 'asignada_por_admin');
    notifications.add(operator.id, 'Nueva recolección asignada', `Recolección en ${p.address} el ${p.scheduledFor}.`, ref(p));
    store.persist();
    return present(p, admin, { withHistory: true });
  }

  function complete(id, body, user) {
    const p = find(id);
    if (p.assigneeId !== user.id) throw forbidden('Esta recolección no está asignada a ti.');
    if (p.status !== 'programada') throw conflict('Esta recolección no está programada.');
    const lat = v.requireNumber(body.lat, 'lat');
    const lng = v.requireNumber(body.lng, 'lng');
    if (!body.photoBase64) throw badRequest('Debes adjuntar una foto de la recolección.');
    const d = distanceMeters(lat, lng, p.lat, p.lng);
    if (rules.DISTANCE_CHECK && d > rules.MAX_RESOLVE_DISTANCE_M) {
      throw new HttpError(
        400,
        `Estás a ${Math.round(d)} m de la dirección. Debes estar a menos de ${rules.MAX_RESOLVE_DISTANCE_M} m.`,
        { code: 'TOO_FAR', distanceMeters: Math.round(d), maxMeters: rules.MAX_RESOLVE_DISTANCE_M }
      );
    }
    p.evidencePhotoUrl = photos.save(body.photoBase64);
    p.completedAt = nowIso();
    p.status = 'completada';
    p.updatedAt = nowIso();
    const hours = Math.round(((Date.now() - Date.parse(p.createdAt)) / 3600000) * 10) / 10;
    log(p, user, 'completada', 'programada', 'completada', '', { hours, distanceMeters: Math.round(d) });
    notifications.add(p.userId, 'Recolección realizada', 'Cuéntanos cómo fue el servicio.', ref(p));
    store.persist();
    return present(p, user, { withHistory: true });
  }

  function cancel(id, user) {
    const p = find(id);
    if (p.userId !== user.id) throw forbidden('Esta solicitud no es tuya.');
    if (!['solicitada', 'programada'].includes(p.status)) throw conflict('Esta solicitud ya no se puede cancelar.');
    const from = p.status;
    const operatorId = p.assigneeId;
    p.status = 'cancelada';
    p.updatedAt = nowIso();
    log(p, user, 'cancelada', from, 'cancelada');
    notifications.add(operatorId, 'Recolección cancelada', `El vecino canceló la recolección en ${p.address}.`, ref(p));
    store.persist();
    return present(p, user, { withHistory: true });
  }

  /** El operador devuelve la solicitud a la cola. */
  function release(id, user) {
    const p = find(id);
    if (p.status !== 'programada') throw conflict('Esta recolección no está programada.');
    if (user.role !== 'admin' && p.assigneeId !== user.id) throw forbidden('Esta recolección no está asignada a ti.');
    p.assigneeId = null;
    p.scheduledFor = null;
    p.status = 'solicitada';
    p.updatedAt = nowIso();
    log(p, user, 'liberada', 'programada', 'solicitada');
    store.persist();
    return present(p, user, { withHistory: true });
  }

  function review(id, body, user) {
    const p = find(id);
    if (p.userId !== user.id) throw forbidden('Esta solicitud no es tuya.');
    if (p.status !== 'completada') throw conflict('Solo puedes calificar recolecciones completadas.');
    if (ratings.forEntity('pickup', p.id)) throw conflict('Ya calificaste esta recolección.');
    ratings.create({ entityType: 'pickup', entityId: p.id, rater: user, operatorId: p.assigneeId, body });
    log(p, user, 'calificada', 'completada', 'completada');
    store.persist();
    return present(p, user, { withHistory: true });
  }

  return { list, get, create, claim, assign, complete, cancel, release, review, present };
}

module.exports = { createPickupService };
