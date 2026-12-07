'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const http = require('node:http');
const os = require('node:os');
const path = require('node:path');
const fs = require('node:fs');

const { createApp } = require('../src/app');
const { createStore } = require('../src/data/store');

let server;
let base;
let store;
const tokens = {};
const uploadsDir = fs.mkdtempSync(path.join(os.tmpdir(), 'chuq-uploads-'));

const api = async (method, url, body, token) => {
  const headers = { 'Content-Type': 'application/json' };
  if (token) headers.Authorization = `Bearer ${token}`;
  const res = await fetch(base + url, { method, headers, body: body ? JSON.stringify(body) : undefined });
  return { status: res.status, json: await res.json().catch(() => null) };
};

const login = async (email, password) => (await api('POST', '/api/auth/login', { email, password })).json.data.token;

const PNG = `data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==`;

// Puntos de prueba separados >200 m entre sí (así no se detectan como duplicados).
let spotCounter = 0;
const spot = () => {
  spotCounter += 1;
  return { lat: -16.4957 - 0.003 * (spotCounter % 8), lng: -68.1336 + 0.003 * Math.floor(spotCounter / 8) };
};

/** Crea un reporte (como `who`) y devuelve el reporte. */
const newReport = async (who = 'vecino', extra = {}) => {
  const p = spot();
  const r = await api('POST', '/api/reports', { category: 'plastico', ...p, confirmNew: true, ...extra }, tokens[who]);
  assert.equal(r.status, 201, JSON.stringify(r.json));
  return r.json.data;
};

const claim = (id, who = 'operador') => api('POST', `/api/reports/${id}/claim`, null, tokens[who]);
const resolveAt = (rep, who = 'operador', over = {}) =>
  api('POST', `/api/reports/${rep.id}/resolve`, { lat: rep.lat, lng: rep.lng, photoBase64: PNG, ...over }, tokens[who]);
const progress = async () => (await api('GET', '/api/stats/progress', null, tokens.vecino)).json.data;

test.before(async () => {
  store = createStore(null);
  server = http.createServer(createApp({ store, uploadsDir }));
  await new Promise((r) => server.listen(0, '127.0.0.1', r));
  base = `http://127.0.0.1:${server.address().port}`;
  tokens.vecino = await login('vecino@ecopaz.bo', 'Vecino123!');
  tokens.operador = await login('operador@ecopaz.bo', 'Operador123!');
  tokens.operador2 = await login('operador2@ecopaz.bo', 'Operador123!');
  tokens.admin = await login('admin@ecopaz.bo', 'Admin123!');
  const reg = await api('POST', '/api/auth/register', { name: 'Vecina Dos', email: 'dos@correo.bo', password: 'Clave12345' });
  tokens.vecino2 = reg.json.data.token;
});

test.after(() => {
  server.close();
  fs.rmSync(uploadsDir, { recursive: true, force: true });
});

// ============================================================ Autenticación
test('health es público', async () => {
  const { status, json } = await api('GET', '/api/health');
  assert.equal(status, 200);
  assert.equal(json.data.status, 'ok');
});

test('sin token → 401; token falso → 401', async () => {
  assert.equal((await api('GET', '/api/reports')).status, 401);
  assert.equal((await api('GET', '/api/reports', null, 'abc.def.ghi')).status, 401);
});

test('login correcto devuelve token y usuario sin contraseña', async () => {
  const { status, json } = await api('POST', '/api/auth/login', { email: 'ADMIN@ecopaz.bo', password: 'Admin123!' });
  assert.equal(status, 200);
  assert.equal(json.data.user.role, 'admin');
  assert.equal(json.data.user.passwordHash, undefined);
});

test('contraseña incorrecta → 401 y bloqueo tras 5 intentos (429)', async () => {
  for (let i = 0; i < 5; i += 1) {
    assert.equal((await api('POST', '/api/auth/login', { email: 'bloqueo@ecopaz.bo', password: 'mala' })).status, 401);
  }
  assert.equal((await api('POST', '/api/auth/login', { email: 'bloqueo@ecopaz.bo', password: 'mala' })).status, 429);
});

test('registro crea siempre un vecino y valida correo/contraseña', async () => {
  const r = await api('POST', '/api/auth/register', { name: 'Ana Paz', email: 'ana@correo.bo', password: 'Clave12345', role: 'admin' });
  assert.equal(r.status, 201);
  assert.equal(r.json.data.user.role, 'vecino');
  assert.equal((await api('POST', '/api/auth/register', { name: 'X Y', email: 'vecino@ecopaz.bo', password: 'Clave12345' })).status, 400);
  assert.equal((await api('POST', '/api/auth/register', { name: 'X Y', email: 'n@correo.bo', password: 'abc' })).status, 400);
  assert.equal((await api('POST', '/api/auth/register', { name: 'X Y', email: 'n@correo.bo', password: 'soloLetrasAqui' })).status, 400);
});

// ================================================================== Roles
test('permisos por rol en administración y atención', async () => {
  assert.equal((await api('GET', '/api/admin/users', null, tokens.vecino)).status, 403);
  assert.equal((await api('GET', '/api/admin/users', null, tokens.operador)).status, 403);
  assert.equal((await api('GET', '/api/admin/users', null, tokens.admin)).status, 200);
  assert.equal((await api('GET', '/api/operator/tasks', null, tokens.vecino)).status, 403);
  assert.equal((await api('GET', '/api/operator/tasks', null, tokens.admin)).status, 403);
  assert.equal((await api('POST', '/api/reports/r1/claim', null, tokens.vecino)).status, 403);
});

test('admin cambia rol, zonas y estado; no puede editarse a sí mismo', async () => {
  const users = (await api('GET', '/api/admin/users', null, tokens.admin)).json.data;
  assert.ok(users.every((u) => u.passwordHash === undefined));
  const v2 = users.find((u) => u.email === 'dos@correo.bo');
  assert.equal((await api('PATCH', `/api/admin/users/${v2.id}`, { role: 'operador', zones: ['Sur'] }, tokens.admin)).json.data.zones[0], 'Sur');
  await api('PATCH', `/api/admin/users/${v2.id}`, { role: 'vecino' }, tokens.admin);
  assert.equal((await api('PATCH', '/api/admin/users/u1', { role: 'vecino' }, tokens.admin)).status, 400);
  assert.equal((await api('PATCH', `/api/admin/users/${v2.id}`, { role: 'dios' }, tokens.admin)).status, 400);
  assert.equal((await api('PATCH', `/api/admin/users/${v2.id}`, { zones: ['Marte'] }, tokens.admin)).status, 400);
});

test('cuenta desactivada no puede entrar ni usar su token', async () => {
  const reg = await api('POST', '/api/auth/register', { name: 'Luis Q', email: 'luis@correo.bo', password: 'Clave12345' });
  await api('PATCH', `/api/admin/users/${reg.json.data.user.id}`, { active: false }, tokens.admin);
  assert.equal((await api('GET', '/api/auth/me', null, reg.json.data.token)).status, 401);
  assert.equal((await api('POST', '/api/auth/login', { email: 'luis@correo.bo', password: 'Clave12345' })).status, 403);
});

// ================================================================ Reportes
test('crear reporte válido; fuera de La Paz y datos inválidos → 400', async () => {
  const r = await api('POST', '/api/reports', { category: 'vidrio', description: 'Botellas', lat: -16.5101, lng: -68.1262 }, tokens.vecino);
  assert.equal(r.status, 201);
  assert.equal(r.json.data.status, 'pendiente');
  assert.equal(r.json.data.userId, 'u3');
  const out = await api('POST', '/api/reports', { category: 'plastico', lat: -17.7833, lng: -63.1821 }, tokens.vecino);
  assert.equal(out.status, 400);
  assert.equal(out.json.error.details.code, 'OUTSIDE_LA_PAZ');
  assert.equal((await api('POST', '/api/reports', { category: 'plastico', lat: 'abc', lng: -68.13 }, tokens.vecino)).status, 400);
  assert.equal((await api('POST', '/api/reports', { category: 'nuclear', lat: -16.49, lng: -68.13 }, tokens.vecino)).status, 400);
});

test('reporte con foto: se guarda y se sirve; formato inválido → 400', async () => {
  const p = spot();
  const r = await api('POST', '/api/reports', { category: 'metal', ...p, photoBase64: PNG }, tokens.vecino);
  assert.equal(r.status, 201);
  assert.match(r.json.data.photoUrl, /^\/uploads\/[0-9a-f-]{36}\.png$/);
  const img = await fetch(base + r.json.data.photoUrl);
  assert.equal(img.status, 200);
  assert.equal(img.headers.get('content-type'), 'image/png');
  const bad = await api('POST', '/api/reports', { category: 'metal', ...spot(), photoBase64: 'data:application/pdf;base64,AAAA' }, tokens.vecino);
  assert.equal(bad.status, 400);
});

test('duplicados: avisa (409), permite apoyar y sube la prioridad', async () => {
  const first = await newReport('vecino', { category: 'papel' });
  const dup = await api('POST', '/api/reports', { category: 'papel', lat: first.lat + 0.0001, lng: first.lng }, tokens.vecino2);
  assert.equal(dup.status, 409);
  assert.equal(dup.json.error.details.code, 'DUPLICATE');
  assert.equal(dup.json.error.details.reportId, first.id);
  // otro tipo de residuo en el mismo lugar NO es duplicado
  const other = await api('POST', '/api/reports', { category: 'vidrio', lat: first.lat, lng: first.lng }, tokens.vecino2);
  assert.equal(other.status, 201);
  // apoyar
  const sup = await api('POST', `/api/reports/${first.id}/support`, null, tokens.vecino2);
  assert.equal(sup.status, 200);
  assert.equal(sup.json.data.priority, 2);
  assert.equal((await api('POST', `/api/reports/${first.id}/support`, null, tokens.vecino2)).status, 400);
  assert.equal((await api('POST', `/api/reports/${first.id}/support`, null, tokens.vecino)).status, 400);
  // "no es el mismo": confirmNew lo permite
  const forced = await api('POST', '/api/reports', { category: 'papel', lat: first.lat, lng: first.lng, confirmNew: true }, tokens.vecino2);
  assert.equal(forced.status, 201);
});

test('listar, filtrar y "mis reportes"', async () => {
  const all = await api('GET', '/api/reports', null, tokens.vecino);
  assert.ok(all.json.data.length >= 3);
  assert.equal(all.json.data[0].reporterName, undefined, 'el vecino no ve nombres de otros');
  const pend = await api('GET', '/api/reports?status=pendiente', null, tokens.vecino);
  assert.ok(pend.json.data.every((r) => r.status === 'pendiente'));
  const mine = await api('GET', '/api/reports/mine', null, tokens.vecino2);
  assert.ok(mine.json.data.every((r) => r.userId !== 'u3'));
  assert.ok(mine.json.data.length >= 2);
});

test('detalle: el vecino solo ve los suyos; el personal ve nombres', async () => {
  assert.equal((await api('GET', '/api/reports/r1', null, tokens.vecino2)).status, 403);
  assert.equal((await api('GET', '/api/reports/zzz', null, tokens.vecino)).status, 404);
  const asOwner = (await api('GET', '/api/reports/r1', null, tokens.vecino)).json.data;
  assert.equal(asOwner.history[0].actorName, 'Vecino', 'el vecino ve solo el rol');
  const asStaff = (await api('GET', '/api/reports/r1', null, tokens.operador)).json.data;
  assert.equal(asStaff.history[0].actorName, 'Vecino de La Paz');
  assert.equal(asStaff.reporterName, 'Vecino de La Paz');
});

// =========================================================== Flujo completo
test('FLUJO: tomar → en camino → resolver → confirmar → cerrado (progreso +kg una sola vez)', async () => {
  const before = await progress();
  const rep = await newReport('vecino', { category: 'escombros' }); // 40 kg
  // fuera de la zona del operador2 (Sur/Mallasa/San Antonio) no puede tomarlo
  assert.equal((await claim(rep.id, 'operador2')).status, 403);
  const c = await claim(rep.id, 'operador');
  assert.equal(c.status, 200);
  assert.equal(c.json.data.status, 'asignado');
  assert.equal((await claim(rep.id, 'operador')).status, 409, 'ya no está disponible');
  // solo el asignado puede avanzar
  assert.equal((await api('POST', `/api/reports/${rep.id}/start`, null, tokens.operador2)).status, 403);
  const s = await api('POST', `/api/reports/${rep.id}/start`, null, tokens.operador);
  assert.equal(s.json.data.status, 'en_camino');

  // resolver exige foto
  assert.equal((await resolveAt(rep, 'operador', { photoBase64: undefined })).status, 400);
  // y estar cerca (<100 m)
  const far = await resolveAt(rep, 'operador', { lat: rep.lat + 0.01 });
  assert.equal(far.status, 400);
  assert.equal(far.json.error.details.code, 'TOO_FAR');
  const ok = await resolveAt(rep);
  assert.equal(ok.status, 200);
  assert.equal(ok.json.data.status, 'por_confirmar');
  assert.match(ok.json.data.evidencePhotoUrl, /^\/uploads\//);
  assert.equal((await progress()).recycledKg, before.recycledKg, 'aún NO suma: falta confirmar');

  // el vecino confirma y califica
  assert.equal((await api('POST', `/api/reports/${rep.id}/review`, { resolved: true, stars: 5 }, tokens.vecino2)).status, 403);
  assert.equal((await api('POST', `/api/reports/${rep.id}/review`, { resolved: true, stars: 9 }, tokens.vecino)).status, 400);
  assert.equal((await api('POST', `/api/reports/${rep.id}/review`, { resolved: true }, tokens.vecino)).status, 400);
  assert.equal((await api('POST', `/api/reports/${rep.id}/review`, { resolved: true, stars: 4, tags: ['inventada'] }, tokens.vecino)).status, 400);
  const rv = await api('POST', `/api/reports/${rep.id}/review`, { resolved: true, stars: 5, tags: ['rapido', 'amable'], comment: 'Excelente' }, tokens.vecino);
  assert.equal(rv.status, 200);
  assert.equal(rv.json.data.status, 'cerrado');
  assert.equal(rv.json.data.rating.stars, 5);
  assert.equal(rv.json.data.rating.raterName, undefined);
  assert.equal((await progress()).recycledKg, before.recycledKg + 40, 'suma al cerrarse');
  assert.equal((await api('POST', `/api/reports/${rep.id}/review`, { resolved: true, stars: 5 }, tokens.vecino)).status, 409);
  assert.equal((await progress()).recycledKg, before.recycledKg + 40, 'no se infla');
});

test('reapertura: el vecino dice que NO se resolvió → vuelve a la cola y cuenta contra el operador', async () => {
  const before = await progress();
  const rep = await newReport('vecino');
  await claim(rep.id);
  await resolveAt(rep);
  // 1-2 estrellas exigen motivo
  assert.equal((await api('POST', `/api/reports/${rep.id}/review`, { resolved: false, stars: 1 }, tokens.vecino)).status, 400);
  const rv = await api('POST', `/api/reports/${rep.id}/review`, { resolved: false, stars: 1, tags: ['dejo_sucio'], comment: 'Sigue la basura' }, tokens.vecino);
  assert.equal(rv.json.data.status, 'reabierto');
  assert.equal(rv.json.data.reopenedCount, 1);
  assert.equal((await progress()).recycledKg, before.recycledKg, 'un reporte reabierto no suma');
  const stats = (await api('GET', '/api/operator/stats', null, tokens.operador)).json.data;
  assert.ok(stats.reopened >= 1);
  // vuelve a la cola de los operadores
  const tasks = (await api('GET', '/api/operator/tasks', null, tokens.operador)).json.data;
  assert.ok(tasks.reports.available.some((r) => r.id === rep.id && r.status === 'reabierto'));
});

test('no resuelto → admin reasigna; inválido; liberar', async () => {
  const a = await newReport('vecino');
  await claim(a.id);
  assert.equal((await api('POST', `/api/reports/${a.id}/unresolvable`, { reason: 'x' }, tokens.operador)).status, 400);
  const nr = await api('POST', `/api/reports/${a.id}/unresolvable`, { reason: 'No hay acceso al lugar' }, tokens.operador);
  assert.equal(nr.json.data.status, 'no_resuelto');
  // el admin lo reasigna al operador2 (el admin no está limitado por zonas)
  assert.equal((await api('POST', `/api/reports/${a.id}/assign`, { operatorId: 'u3' }, tokens.admin)).status, 400);
  assert.equal((await api('POST', `/api/reports/${a.id}/assign`, { operatorId: 'u2' }, tokens.operador)).status, 403);
  const as = await api('POST', `/api/reports/${a.id}/assign`, { operatorId: 'u4' }, tokens.admin);
  assert.equal(as.json.data.status, 'asignado');
  assert.equal(as.json.data.assigneeName, 'Operador Zona Sur');
  const myTasks = (await api('GET', '/api/operator/tasks', null, tokens.operador2)).json.data;
  assert.ok(myTasks.reports.mine.some((r) => r.id === a.id));
  // liberar devuelve a la cola
  const rl = await api('POST', `/api/reports/${a.id}/release`, null, tokens.operador2);
  assert.equal(rl.json.data.status, 'pendiente');

  // inválido: motivo obligatorio, lo hace el asignado o el admin
  const b = await newReport('vecino');
  assert.equal((await api('POST', `/api/reports/${b.id}/invalid`, { reason: 'Falso reporte' }, tokens.operador)).status, 403, 'sin asignación no puede');
  await claim(b.id);
  assert.equal((await api('POST', `/api/reports/${b.id}/invalid`, { reason: '' }, tokens.operador)).status, 400);
  const inv = await api('POST', `/api/reports/${b.id}/invalid`, { reason: 'Era un terreno limpio' }, tokens.operador);
  assert.equal(inv.json.data.status, 'invalido');
  const users = (await api('GET', '/api/admin/users', null, tokens.admin)).json.data;
  assert.ok(users.find((u) => u.id === 'u3').invalidReports >= 1);
  const zones = (await api('GET', '/api/zones/analysis', null, tokens.vecino)).json.data;
  assert.ok(zones.every((z) => ['alta', 'media', 'baja'].includes(z.severity)));
});

test('un operador no puede atender ni confirmar un reporte propio', async () => {
  const mine = await newReport('operador');
  assert.equal((await claim(mine.id, 'operador')).status, 403);
  assert.equal((await api('POST', `/api/reports/${mine.id}/assign`, { operatorId: 'u2' }, tokens.admin)).status, 400);
  // otro operador lo atiende y el operador-autor puede confirmarlo
  await api('POST', `/api/reports/${mine.id}/assign`, { operatorId: 'u4' }, tokens.admin);
  const rep = (await api('GET', `/api/reports/${mine.id}`, null, tokens.operador)).json.data;
  await api('POST', `/api/reports/${mine.id}/start`, null, tokens.operador2);
  assert.equal((await resolveAt(rep, 'operador2')).status, 200);
  const rv = await api('POST', `/api/reports/${mine.id}/review`, { resolved: true, stars: 4 }, tokens.operador);
  assert.equal(rv.json.data.status, 'cerrado');
});

test('cierre automático a las 72 h y devolución a la cola por inactividad', async () => {
  const before = await progress();
  const a = await newReport('vecino', { category: 'metal' }); // 10 kg
  await claim(a.id);
  await resolveAt(a);
  const stored = store.data.reports.find((r) => r.id === a.id);
  stored.resolvedAt = new Date(Date.now() - 100 * 3600 * 1000).toISOString();
  await api('GET', '/api/reports/mine', null, tokens.vecino); // cualquier petición ejecuta el barrido
  const closed = (await api('GET', `/api/reports/${a.id}`, null, tokens.vecino)).json.data;
  assert.equal(closed.status, 'cerrado');
  assert.equal(closed.autoClosed, true);
  assert.equal((await progress()).recycledKg, before.recycledKg + 10);

  const b = await newReport('vecino');
  await claim(b.id);
  store.data.reports.find((r) => r.id === b.id).updatedAt = new Date(Date.now() - 100 * 3600 * 1000).toISOString();
  await api('GET', '/api/reports/mine', null, tokens.vecino);
  const freed = (await api('GET', `/api/reports/${b.id}`, null, tokens.vecino)).json.data;
  assert.equal(freed.status, 'pendiente');
  assert.equal(freed.assigneeName, null);
  assert.ok(freed.history.some((h) => h.action === 'liberado_automatico'));
});

test('tareas del operador: sus asignados y la cola de SUS zonas', async () => {
  const sur = await api('POST', '/api/reports', { category: 'organico', lat: -16.54, lng: -68.085, confirmNew: true }, tokens.vecino);
  assert.equal(sur.json.data.zone, 'Sur');
  const t1 = (await api('GET', '/api/operator/tasks', null, tokens.operador2)).json.data;
  assert.ok(t1.reports.available.some((r) => r.id === sur.json.data.id));
  assert.ok(t1.reports.available.every((r) => ['Sur', 'Mallasa', 'San Antonio'].includes(r.zone)));
  assert.ok(t1.reports.available.every((r) => r.reporterName), 'el personal ve quién reportó');
});

// ===================================================== Calificaciones
test('calificaciones: el operador no ve quién calificó; el admin sí; apelación y revisión', async () => {
  const mine = (await api('GET', '/api/operator/stats', null, tokens.operador)).json.data;
  assert.ok(mine.rating.count >= 2);
  assert.ok(mine.rating.average >= 1 && mine.rating.average <= 5);
  assert.ok(mine.recent.length >= 2);
  assert.ok(mine.recent.every((r) => r.raterName === undefined && r.operatorName === undefined));

  const low = mine.recent.find((r) => r.stars === 1);
  assert.equal((await api('POST', `/api/ratings/${low.id}/appeal`, { text: 'ok' }, tokens.operador)).status, 400);
  assert.equal((await api('POST', `/api/ratings/${low.id}/appeal`, { text: 'La vecina no estaba en casa' }, tokens.operador2)).status, 403);
  const ap = await api('POST', `/api/ratings/${low.id}/appeal`, { text: 'La vecina no estaba en casa' }, tokens.operador);
  assert.ok(ap.json.data.appeal.text);

  const adminList = (await api('GET', '/api/admin/ratings', null, tokens.admin)).json.data;
  const seen = adminList.find((r) => r.id === low.id);
  assert.equal(seen.raterName, 'Vecino de La Paz');
  assert.equal(seen.operatorName, 'Operador Municipal');
  const rv = await api('PATCH', `/api/admin/ratings/${low.id}`, { reviewed: true, adminNote: 'Revisado' }, tokens.admin);
  assert.equal(rv.json.data.reviewed, true);
  assert.equal((await api('PATCH', `/api/admin/ratings/${low.id}`, { reviewed: true }, tokens.operador)).status, 403);

  const ov = (await api('GET', '/api/admin/operators', null, tokens.admin)).json.data;
  assert.ok(ov.length >= 2);
  assert.ok(ov.every((o) => o.rating && typeof o.reopenRate === 'number'));
});

test('resumen del admin', async () => {
  const s = (await api('GET', '/api/admin/summary', null, tokens.admin)).json.data;
  assert.ok(s.users.total >= 5);
  assert.ok(s.reports.total >= 10);
  assert.ok(s.reports.byStatus.cerrado >= 1);
  assert.ok(s.reports.autoClosed >= 1);
  assert.equal((await api('GET', '/api/admin/summary', null, tokens.vecino)).status, 403);
});

// ================================================================ Recolección
test('recolección: la pide el vecino, la atiende el operador (fecha, foto y cercanía)', async () => {
  const body = { address: 'Av. Arce 2000', lat: -16.5105, lng: -68.1262, materials: ['vidrio'] };
  assert.equal((await api('POST', '/api/pickups', body, tokens.operador)).status, 403, 'el operador no pide recolecciones');
  assert.equal((await api('POST', '/api/pickups', { ...body, lat: -17.3895, lng: -66.1568 }, tokens.vecino)).status, 400);
  const created = await api('POST', '/api/pickups', body, tokens.vecino);
  assert.equal(created.status, 201);
  const id = created.json.data.id;

  assert.equal((await api('GET', '/api/pickups', null, tokens.vecino2)).json.data.length, 0, 'cada vecino ve solo las suyas');
  assert.equal((await api('GET', `/api/pickups/${id}`, null, tokens.vecino2)).status, 403);

  const tomorrow = new Date(Date.now() + 86400000).toISOString().slice(0, 10);
  assert.equal((await api('POST', `/api/pickups/${id}/claim`, { scheduledFor: '2020-01-01' }, tokens.operador)).status, 400);
  assert.equal((await api('POST', `/api/pickups/${id}/claim`, {}, tokens.operador)).status, 400);
  assert.equal((await api('POST', `/api/pickups/${id}/claim`, { scheduledFor: tomorrow }, tokens.operador2)).status, 403, 'zona ajena');
  const cl = await api('POST', `/api/pickups/${id}/claim`, { scheduledFor: tomorrow }, tokens.operador);
  assert.equal(cl.json.data.status, 'programada');

  const pos = { lat: body.lat, lng: body.lng };
  assert.equal((await api('POST', `/api/pickups/${id}/complete`, { ...pos }, tokens.operador)).status, 400, 'sin foto');
  assert.equal((await api('POST', `/api/pickups/${id}/complete`, { lat: -16.4, lng: -68.1, photoBase64: PNG }, tokens.operador)).status, 400, 'lejos');
  assert.equal((await api('POST', `/api/pickups/${id}/complete`, { ...pos, photoBase64: PNG }, tokens.operador2)).status, 403);
  const done = await api('POST', `/api/pickups/${id}/complete`, { ...pos, photoBase64: PNG }, tokens.operador);
  assert.equal(done.json.data.status, 'completada');

  assert.equal((await api('POST', `/api/pickups/${id}/review`, { stars: 5 }, tokens.vecino2)).status, 403);
  const rv = await api('POST', `/api/pickups/${id}/review`, { stars: 5, tags: ['rapido'] }, tokens.vecino);
  assert.equal(rv.status, 200);
  assert.equal(rv.json.data.rating.stars, 5);
  assert.equal((await api('POST', `/api/pickups/${id}/review`, { stars: 5 }, tokens.vecino)).status, 409);
});

test('recolección: cancelar, liberar y asignación del admin', async () => {
  const body = { address: 'Calle 21 de Calacoto', lat: -16.54, lng: -68.083, materials: ['papel'] };
  const p = (await api('POST', '/api/pickups', body, tokens.vecino)).json.data;
  const tomorrow = new Date(Date.now() + 86400000).toISOString().slice(0, 10);
  const as = await api('POST', `/api/pickups/${p.id}/assign`, { operatorId: 'u4', scheduledFor: tomorrow }, tokens.admin);
  assert.equal(as.json.data.status, 'programada');
  assert.equal((await api('POST', `/api/pickups/${p.id}/assign`, { operatorId: 'u3', scheduledFor: tomorrow }, tokens.admin)).status, 400);
  const rl = await api('POST', `/api/pickups/${p.id}/release`, null, tokens.operador2);
  assert.equal(rl.json.data.status, 'solicitada');
  assert.equal((await api('POST', `/api/pickups/${p.id}/cancel`, null, tokens.vecino2)).status, 403);
  const cn = await api('POST', `/api/pickups/${p.id}/cancel`, null, tokens.vecino);
  assert.equal(cn.json.data.status, 'cancelada');
  assert.equal((await api('POST', `/api/pickups/${p.id}/cancel`, null, tokens.vecino)).status, 409);
});

// ================================================================ Recicladores
test('recicladores: el reciclador se postula, solo el admin verifica; el teléfono no se publica antes', async () => {
  const body = { name: 'María Quispe', phone: '71234567', ci: '7654321', experience: '5 años reciclando', materials: ['plastico', 'papel'], zone: 'Sur' };
  const created = await api('POST', '/api/recyclers', body, tokens.vecino);
  assert.equal(created.status, 201);
  assert.equal(created.json.data.status, 'pendiente');
  const id = created.json.data.id;
  const other = (await api('GET', '/api/recyclers', null, tokens.vecino2)).json.data;
  assert.ok(!other.some((r) => r.id === id), 'otro vecino no ve los pendientes');
  assert.ok(other.length >= 2, 'sí ve los aprobados');
  assert.equal((await api('PATCH', `/api/recyclers/${id}/status`, { status: 'aprobado' }, tokens.vecino)).status, 403);
  assert.equal((await api('PATCH', `/api/recyclers/${id}/status`, { status: 'aprobado' }, tokens.operador)).status, 403, 'el operador no verifica');
  assert.equal((await api('PATCH', `/api/recyclers/${id}/status`, { status: 'otro' }, tokens.admin)).status, 400);
  assert.equal((await api('PATCH', `/api/recyclers/${id}/status`, { status: 'aprobado' }, tokens.admin)).json.data.status, 'aprobado');
  assert.ok((await api('GET', '/api/recyclers', null, tokens.vecino2)).json.data.some((r) => r.id === id));
  // el operador ya no auto-aprueba al cargar; solo el admin carga verificado
  assert.equal((await api('POST', '/api/recyclers', body, tokens.operador)).json.data.status, 'pendiente');
  assert.equal((await api('POST', '/api/recyclers', body, tokens.admin)).json.data.status, 'aprobado');
  assert.equal((await api('POST', '/api/recyclers', { name: 'X', phone: '1', materials: [], zone: 'Marte' }, tokens.vecino)).status, 400);
  const pend = (await api('GET', '/api/recyclers?status=pendiente', null, tokens.operador)).json.data;
  assert.ok(pend.every((r) => r.status === 'pendiente'));
});

// =========================================================== Resto de módulos
test('contenedores: lista y más cercano', async () => {
  const list = await api('GET', '/api/containers', null, tokens.vecino);
  assert.ok(list.json.data.length >= 5);
  const near = await api('GET', '/api/containers/nearest?lat=-16.4957&lng=-68.1336', null, tokens.vecino);
  assert.equal(near.json.data.name, 'Plaza Murillo');
  assert.equal((await api('GET', '/api/containers/nearest', null, tokens.vecino)).status, 400);
});

test('notificaciones: privadas, con referencia y marcar leídas', async () => {
  const v = (await api('GET', '/api/notifications', null, tokens.vecino)).json.data;
  const a = (await api('GET', '/api/notifications', null, tokens.admin)).json.data;
  assert.ok(v.length >= 4);
  assert.ok(a.every((n) => n.userId === 'u1'));
  assert.ok(v.some((n) => n.refType === 'report' && n.refId), 'abren el detalle del reporte');
  assert.equal((await api('PATCH', `/api/notifications/${v[0].id}/read`, null, tokens.admin)).status, 404);
  const unread = v.find((n) => !n.read);
  assert.equal((await api('PATCH', `/api/notifications/${unread.id}/read`, null, tokens.vecino)).json.data.read, true);
  assert.ok((await api('PATCH', '/api/notifications/read-all', null, tokens.vecino)).json.data.every((n) => n.read));
});

test('perfil: obtener (con rol), actualizar y validar', async () => {
  const p = await api('GET', '/api/profile', null, tokens.vecino);
  assert.equal(p.json.data.role, 'vecino');
  assert.ok(p.json.data.stats.reports >= 3);
  const u = await api('PATCH', '/api/profile', { name: 'Vecino Nuevo', phone: '71111111' }, tokens.vecino);
  assert.equal(u.json.data.name, 'Vecino Nuevo');
  assert.equal((await api('PATCH', '/api/profile', { email: 'no-es-correo' }, tokens.vecino)).status, 400);
  assert.equal((await api('PATCH', '/api/profile', { email: 'admin@ecopaz.bo' }, tokens.vecino)).status, 400);
});

test('JSON inválido, ruta inexistente, método no permitido y path traversal', async () => {
  const res = await fetch(base + '/api/auth/login', { method: 'POST', body: '{malo', headers: { 'Content-Type': 'application/json' } });
  assert.equal(res.status, 400);
  assert.equal((await api('GET', '/api/nada')).status, 404);
  assert.equal((await api('DELETE', '/api/health')).status, 405);
  assert.equal((await fetch(base + '/uploads/..%2f..%2fpackage.json')).status, 404);
});

test('el progreso inicial es 85%', async () => {
  const fresh = createStore(null);
  assert.equal(Math.round((fresh.data.recycling.recycledKg / fresh.data.recycling.goalKg) * 100), 85);
});

// ================================================================ Migración
test('migración: una base de datos antigua se actualiza sin perder datos', () => {
  const old = {
    counters: { report: 3, recycler: 2, pickup: 1, notification: 1 },
    user: { id: 'u1', name: 'Viejo' },
    recycling: { goalKg: 1000, recycledKg: 850 },
    containers: [],
    reports: [
      { id: 'r1', category: 'plastico', lat: -16.49, lng: -68.13, zone: 'Centro', status: 'en_proceso', createdAt: new Date().toISOString() },
      { id: 'r2', category: 'plastico', lat: -16.49, lng: -68.13, zone: 'Centro', status: 'resuelto', createdAt: new Date().toISOString() },
    ],
    recyclers: [{ id: 'rc1', name: 'A', phone: '70000000', materials: ['papel'], zone: 'Sur', createdAt: new Date().toISOString() }],
    pickups: [{ id: 'p1', address: 'x', lat: -16.5, lng: -68.1, zone: 'Centro', materials: ['papel'], status: 'solicitada', createdAt: new Date().toISOString() }],
    notifications: [{ id: 'n1', title: 'x', body: 'y', read: false, createdAt: new Date().toISOString() }],
  };
  const file = path.join(os.tmpdir(), `old_db_${Date.now()}.json`);
  fs.writeFileSync(file, JSON.stringify(old));
  const s = createStore(file);
  fs.rmSync(file, { force: true });
  assert.ok(s.data.users.length >= 4);
  assert.equal(s.data.user, undefined);
  assert.equal(s.data.reports[0].status, 'asignado');
  assert.equal(s.data.reports[1].status, 'cerrado');
  assert.equal(s.data.reports[1].kgCounted, true, 'no se vuelve a sumar al progreso');
  assert.equal(s.data.recyclers[0].status, 'aprobado');
  assert.equal(s.data.pickups[0].assigneeId, null);
  assert.ok(s.data.users.find((u) => u.role === 'operador').zones.length > 0);
  assert.ok(Array.isArray(s.data.history) && Array.isArray(s.data.ratings));
});

// ---------- Postulación de operador (trabajador) ----------

test('postulación de operador: crea solicitud pendiente, el admin la aprueba y confirma zonas', async () => {
  const reg = await api('POST', '/api/auth/register-operator', {
    name: 'Pedro Postulante',
    email: 'pedro.post@correo.bo',
    password: 'Trabajo123',
    experience: '3 años en recojo de reciclaje',
    zones: ['Sur', 'Mallasa'],
  });
  assert.equal(reg.status, 201, JSON.stringify(reg.json));
  const applicant = reg.json.data.user;
  assert.equal(applicant.role, 'vecino', 'entra como vecino mientras espera');
  assert.equal(applicant.operatorApp.status, 'pending');

  // El admin ve la solicitud en la lista de pendientes.
  const list = await api('GET', '/api/admin/operator-requests', null, tokens.admin);
  assert.equal(list.status, 200);
  const found = list.json.data.find((u) => u.id === applicant.id);
  assert.ok(found, 'la solicitud aparece para el admin');
  assert.deepEqual(found.requestedZones, ['Sur', 'Mallasa']);

  // El admin aprueba confirmando solo una zona.
  const dec = await api('PATCH', `/api/admin/operator-requests/${applicant.id}`,
    { status: 'aprobado', zones: ['Sur'] }, tokens.admin);
  assert.equal(dec.status, 200, JSON.stringify(dec.json));
  assert.equal(dec.json.data.role, 'operador');
  assert.deepEqual(dec.json.data.zones, ['Sur']);

  // Ya no sigue pendiente.
  const after = await api('GET', '/api/admin/operator-requests', null, tokens.admin);
  assert.ok(!after.json.data.find((u) => u.id === applicant.id), 'ya no está pendiente');
});

test('postulación de operador: el admin puede rechazarla y la cuenta sigue siendo vecino', async () => {
  const reg = await api('POST', '/api/auth/register-operator', {
    name: 'Ana Rechazada', email: 'ana.rech@correo.bo', password: 'Trabajo123', zones: ['Centro'],
  });
  assert.equal(reg.status, 201);
  const id = reg.json.data.user.id;
  const dec = await api('PATCH', `/api/admin/operator-requests/${id}`, { status: 'rechazado' }, tokens.admin);
  assert.equal(dec.status, 200, JSON.stringify(dec.json));
  assert.equal(dec.json.data.role, 'vecino');
  assert.equal(dec.json.data.operatorApp.status, 'rejected');
});

test('postulación de operador: solo el administrador ve y decide las solicitudes', async () => {
  const list = await api('GET', '/api/admin/operator-requests', null, tokens.vecino);
  assert.equal(list.status, 403, 'un vecino no puede ver las solicitudes');
});

test('postulación de operador: se exige al menos una zona', async () => {
  const bad = await api('POST', '/api/auth/register-operator', {
    name: 'Sin Zona', email: 'sinzona@correo.bo', password: 'Trabajo123', zones: [],
  });
  assert.equal(bad.status, 400, 'sin zonas debe rechazarse');
});
