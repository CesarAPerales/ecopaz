'use strict';

const fs = require('node:fs');
const path = require('node:path');
const { buildSeed } = require('./seed');

/** Completa bases de datos antiguas con los campos nuevos (sin perder datos). */
function migrate(data) {
  const seed = buildSeed();
  const nowIso = new Date().toISOString();

  if (!Array.isArray(data.users) || data.users.length === 0) data.users = seed.users;
  if (!data.secret) data.secret = seed.secret;
  data.counters = data.counters || {};
  data.counters.user = Math.max(data.counters.user || 0, data.users.length);
  delete data.user; // perfil único antiguo

  const owner = 'u3';
  for (const list of [data.reports, data.recyclers, data.pickups, data.notifications]) {
    (list || []).forEach((item) => {
      if (!item.userId) item.userId = owner;
    });
  }

  // Operadores antiguos sin zonas: reciben todas, para que sigan viendo la cola.
  const allZones = ['Centro', 'Cotahuma', 'Max Paredes', 'Periférica', 'San Antonio', 'Sur', 'Mallasa'];
  data.users.forEach((u) => {
    if (!Array.isArray(u.zones)) u.zones = u.role === 'operador' ? [...allZones] : [];
  });
  if (!data.users.some((u) => u.id === 'u4')) {
    const extra = seed.users.find((u) => u.id === 'u4');
    if (extra && !data.users.some((u) => u.email === extra.email)) data.users.push(extra);
    data.counters.user = Math.max(data.counters.user, data.users.length);
  }

  data.history = data.history || [];
  data.ratings = data.ratings || [];
  data.recyclerRatings = data.recyclerRatings || [];
  data.counters.history = Math.max(data.counters.history || 0, data.history.length);
  data.counters.rating = Math.max(data.counters.rating || 0, data.ratings.length);
  data.counters.recyclerRating = Math.max(data.counters.recyclerRating || 0, data.recyclerRatings.length);

  // Estados antiguos de los reportes.
  (data.reports || []).forEach((r) => {
    if (r.status === 'en_proceso') {
      r.status = 'asignado';
      r.assigneeId = r.assigneeId || 'u2';
      r.assignedAt = r.assignedAt || nowIso;
      r.updatedAt = nowIso;
    } else if (r.status === 'resuelto') {
      r.status = 'cerrado';
      r.kgCounted = true; // ya se había sumado al progreso
    }
    r.supports = r.supports || [];
    r.reopenedCount = r.reopenedCount || 0;
    r.assigneeId = r.assigneeId || null;
    r.updatedAt = r.updatedAt || r.createdAt;
    r.reporterRole = r.reporterRole || 'vecino';
  });
  (data.recyclers || []).forEach((r) => {
    r.status = r.status || 'aprobado';
  });
  (data.pickups || []).forEach((p) => {
    p.assigneeId = p.assigneeId || null;
    p.scheduledFor = p.scheduledFor || null;
    p.updatedAt = p.updatedAt || p.createdAt;
  });
  return data;
}

/**
 * Almacén simple en memoria con persistencia en archivo JSON.
 * Si `filePath` es null, funciona solo en memoria (útil para pruebas).
 */
function createStore(filePath = null) {
  let data = null;

  if (filePath && fs.existsSync(filePath)) {
    try {
      data = migrate(JSON.parse(fs.readFileSync(filePath, 'utf8')));
    } catch {
      data = null; // archivo corrupto → se regenera con datos iniciales
    }
  }
  if (!data) data = buildSeed();

  function persist() {
    if (!filePath) return;
    fs.mkdirSync(path.dirname(filePath), { recursive: true });
    const tmp = `${filePath}.tmp`;
    fs.writeFileSync(tmp, JSON.stringify(data, null, 2));
    fs.renameSync(tmp, filePath);
  }

  function nextId(kind, prefix) {
    data.counters[kind] = (data.counters[kind] || 0) + 1;
    return `${prefix}${data.counters[kind]}`;
  }

  persist();
  return {
    get data() { return data; },
    nextId,
    persist,
  };
}

module.exports = { createStore };
