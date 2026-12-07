'use strict';

const { badRequest, notFound } = require('../utils/errors');
const v = require('../utils/validators');
const { publicUser, ROLES } = require('./authService');
const { ZONES } = require('./zoneService');

function createAdminService(store, { notifications, operators, ratings }) {
  function listUsers() {
    const d = store.data;
    return d.users.map((u) => ({
      ...publicUser(u),
      reports: d.reports.filter((r) => r.userId === u.id).length,
      invalidReports: d.reports.filter((r) => r.userId === u.id && r.status === 'invalido').length,
    }));
  }

  /** Cambia rol, estado y zonas de una cuenta. Un admin no puede modificarse a sí mismo. */
  function updateUser(actor, id, body) {
    const target = store.data.users.find((u) => u.id === id);
    if (!target) throw notFound('Usuario no encontrado');
    if (target.id === actor.id) {
      throw badRequest('No puedes cambiar tu propio rol ni desactivar tu cuenta.');
    }

    if (body.role !== undefined) {
      if (!ROLES.includes(body.role)) throw badRequest(`Rol inválido. Usa: ${ROLES.join(', ')}.`);
      target.role = body.role;
    }
    if (body.active !== undefined) {
      if (typeof body.active !== 'boolean') throw badRequest('El campo "active" debe ser true o false.');
      target.active = body.active;
    }
    if (body.zones !== undefined) {
      if (!Array.isArray(body.zones)) throw badRequest('"zones" debe ser una lista.');
      const valid = ZONES.map((z) => z.name);
      body.zones.forEach((z) => v.requireEnum(z, 'zones', valid));
      target.zones = [...new Set(body.zones)];
    }
    if (target.role !== 'operador') target.zones = target.zones || [];
    if (body.role !== undefined) {
      notifications.add(target.id, 'Tu rol fue actualizado', `Ahora tu rol es "${target.role}".`);
    }
    store.persist();
    return publicUser(target);
  }

  /** Lista las postulaciones a operador que están pendientes de revisión. */
  function listOperatorRequests() {
    return store.data.users
      .filter((u) => u.operatorApp && u.operatorApp.status === 'pending')
      .map((u) => ({
        ...publicUser(u),
        experience: u.operatorApp.experience || '',
        requestedZones: u.operatorApp.requestedZones || [],
        appliedAt: u.operatorApp.createdAt,
      }));
  }

  /** El admin acepta o rechaza una solicitud para ser operador. */
  function decideOperatorRequest(actor, id, body) {
    const target = store.data.users.find((u) => u.id === id);
    if (!target) throw notFound('Usuario no encontrado');
    if (!target.operatorApp || target.operatorApp.status !== 'pending') {
      throw badRequest('Esta cuenta no tiene una solicitud de operador pendiente.');
    }
    const status = v.requireEnum(body.status, 'status', ['aprobado', 'rechazado']);
    if (status === 'aprobado') {
      let zones = target.operatorApp.requestedZones || [];
      if (body.zones !== undefined) {
        if (!Array.isArray(body.zones)) throw badRequest('"zones" debe ser una lista.');
        const valid = ZONES.map((z) => z.name);
        body.zones.forEach((z) => v.requireEnum(z, 'zones', valid));
        zones = body.zones;
      }
      if (zones.length === 0) throw badRequest('Asigna al menos una zona al aprobar.');
      target.role = 'operador';
      target.zones = [...new Set(zones)];
      target.operatorApp.status = 'approved';
      notifications.add(
        target.id,
        'Solicitud aprobada',
        `Ahora eres operador. Zonas asignadas: ${target.zones.join(', ')}.`
      );
    } else {
      target.operatorApp.status = 'rejected';
      target.operatorApp.reason = v.optionalString(body.reason, 'reason', 200);
      notifications.add(
        target.id,
        'Solicitud rechazada',
        'Tu solicitud para ser operador no fue aprobada por el administrador.'
      );
    }
    store.persist();
    return {
      ...publicUser(target),
      experience: target.operatorApp.experience || '',
      requestedZones: target.operatorApp.requestedZones || [],
      appliedAt: target.operatorApp.createdAt,
    };
  }

  /** Resumen para el panel del admin. */
  function summary() {
    const d = store.data;
    const byStatus = {};
    d.reports.forEach((r) => (byStatus[r.status] = (byStatus[r.status] || 0) + 1));
    const pickupsByStatus = {};
    d.pickups.forEach((p) => (pickupsByStatus[p.status] = (pickupsByStatus[p.status] || 0) + 1));
    const rating = ratings.summarize(d.ratings);
    const resolvedHours = d.history
      .filter((h) => h.action === 'resuelto' && h.meta && typeof h.meta.hours === 'number')
      .map((h) => h.meta.hours);
    return {
      users: {
        total: d.users.length,
        vecinos: d.users.filter((u) => u.role === 'vecino').length,
        operadores: d.users.filter((u) => u.role === 'operador').length,
        admins: d.users.filter((u) => u.role === 'admin').length,
      },
      reports: {
        total: d.reports.length,
        byStatus,
        needsAttention: (byStatus.no_resuelto || 0) + (byStatus.reabierto || 0),
        autoClosed: d.history.filter((h) => h.action === 'cierre_automatico').length,
      },
      pickups: { total: d.pickups.length, byStatus: pickupsByStatus },
      pendingRecyclers: d.recyclers.filter((r) => r.status === 'pendiente').length,
      pendingOperators: d.users.filter((u) => u.operatorApp && u.operatorApp.status === 'pending').length,
      avgResolutionHours: resolvedHours.length
        ? Math.round((resolvedHours.reduce((a, b) => a + b, 0) / resolvedHours.length) * 10) / 10
        : null,
      rating,
      unreviewedLowRatings: d.ratings.filter((r) => r.stars <= 2 && !r.reviewed).length,
    };
  }

  function listRatings() {
    return [...store.data.ratings]
      .sort((a, b) => b.createdAt.localeCompare(a.createdAt))
      .map((r) => ratings.present(r, { role: 'admin' }));
  }

  return {
    listUsers,
    updateUser,
    listOperatorRequests,
    decideOperatorRequest,
    summary,
    listRatings,
    operators: operators.overview,
  };
}

module.exports = { createAdminService };
