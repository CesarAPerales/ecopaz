'use strict';

const Router = require('../utils/router');

const OPERATOR = ['operador'];
const VECINO = ['vecino'];
const STAFF = ['operador', 'admin'];
const ADMIN = ['admin'];

/**
 * Niveles de acceso (3.er parámetro):
 *   'public'  → sin sesión
 *   'auth'    → cualquier usuario con sesión (por defecto)
 *   [roles]   → solo esos roles
 *
 * Reglas más finas (¿es el dueño? ¿es el operador asignado? ¿está en su zona?)
 * se validan dentro de los servicios.
 */
function buildRouter(c) {
  const r = new Router();

  r.get('/api/health', c.health, 'public');
  r.get('/api/config', c.config, 'public');

  // Sesión
  r.post('/api/auth/register', c.auth.register, 'public');
  r.post('/api/auth/register-operator', c.auth.registerOperator, 'public'); // postulación de trabajador
  r.post('/api/auth/login', c.auth.login, 'public');
  r.get('/api/auth/me', c.auth.me);

  // Reportes (el orden importa: /mine antes de /:id)
  r.get('/api/reports', c.reports.list);
  r.get('/api/reports/mine', c.reports.mine);
  r.post('/api/reports', c.reports.create);
  r.get('/api/reports/:id', c.reports.get);
  r.post('/api/reports/:id/support', c.reports.support);
  r.post('/api/reports/:id/review', c.reports.review);
  r.post('/api/reports/:id/claim', c.reports.claim, OPERATOR);
  r.post('/api/reports/:id/assign', c.reports.assign, ADMIN);
  r.post('/api/reports/:id/start', c.reports.start, OPERATOR);
  r.post('/api/reports/:id/resolve', c.reports.resolve, OPERATOR);
  r.post('/api/reports/:id/unresolvable', c.reports.unresolvable, OPERATOR);
  r.post('/api/reports/:id/invalid', c.reports.invalid, STAFF);
  r.post('/api/reports/:id/release', c.reports.release, STAFF);

  r.get('/api/containers', c.containers.list);
  r.get('/api/containers/nearest', c.containers.nearest);

  r.get('/api/zones/analysis', c.zones.analysis);

  // Recicladores: el vecino propone, el personal aprueba
  r.get('/api/recyclers', c.recyclers.list);
  r.post('/api/recyclers', c.recyclers.create, 'public'); // el reciclador se postula sin cuenta
  r.patch('/api/recyclers/:id/status', c.recyclers.setStatus, ADMIN); // solo el admin verifica (entrevista)
  r.post('/api/recyclers/:id/rate', c.recyclers.rate, VECINO); // el vecino califica al reciclador

  // Recolecciones: las pide el vecino, las atiende el operador
  r.get('/api/pickups', c.pickups.list);
  r.post('/api/pickups', c.pickups.create, VECINO);
  r.get('/api/pickups/:id', c.pickups.get);
  r.post('/api/pickups/:id/claim', c.pickups.claim, OPERATOR);
  r.post('/api/pickups/:id/assign', c.pickups.assign, ADMIN);
  r.post('/api/pickups/:id/complete', c.pickups.complete, OPERATOR);
  r.post('/api/pickups/:id/cancel', c.pickups.cancel, VECINO);
  r.post('/api/pickups/:id/release', c.pickups.release, STAFF);
  r.post('/api/pickups/:id/review', c.pickups.review, VECINO);

  r.get('/api/notifications', c.notifications.list);
  r.patch('/api/notifications/read-all', c.notifications.markAllRead);
  r.patch('/api/notifications/:id/read', c.notifications.markRead);

  r.get('/api/stats/progress', c.stats.progress);

  r.get('/api/profile', c.profile.get);
  r.patch('/api/profile', c.profile.update);

  // Operador
  r.get('/api/operator/tasks', c.operator.tasks, OPERATOR);
  r.get('/api/operator/stats', c.operator.stats, OPERATOR);
  r.post('/api/ratings/:id/appeal', c.operator.appeal, OPERATOR);

  // Administración
  r.get('/api/admin/summary', c.admin.summary, ADMIN);
  r.get('/api/admin/users', c.admin.users, ADMIN);
  r.patch('/api/admin/users/:id', c.admin.updateUser, ADMIN);
  r.get('/api/admin/operator-requests', c.admin.operatorRequests, ADMIN); // solicitudes de trabajador
  r.patch('/api/admin/operator-requests/:id', c.admin.decideOperatorRequest, ADMIN); // aprobar o rechazar
  r.get('/api/admin/operators', c.admin.operators, ADMIN);
  r.get('/api/admin/ratings', c.admin.ratings, ADMIN);
  r.patch('/api/admin/ratings/:id', c.admin.reviewRating, ADMIN);

  return r;
}

module.exports = { buildRouter };
