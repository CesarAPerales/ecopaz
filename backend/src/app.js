'use strict';

const env = require('./config/env');
const laPaz = require('./config/laPaz');
const { createStore } = require('./data/store');
const { buildRouter } = require('./routes');
const { createControllers } = require('./controllers');
const { cors } = require('./middleware/cors');
const { handleError } = require('./middleware/errorHandler');
const { serveUploads } = require('./middleware/staticUploads');
const { sendJson, readJsonBody } = require('./utils/http');

const { createNotificationService } = require('./services/notificationService');
const { createReportService } = require('./services/reportService');
const { createContainerService } = require('./services/containerService');
const { createZoneService } = require('./services/zoneService');
const { createRecyclerService } = require('./services/recyclerService');
const { createPickupService } = require('./services/pickupService');
const { createStatsService } = require('./services/statsService');
const { createProfileService } = require('./services/profileService');
const { createAuthService } = require('./services/authService');
const { createAdminService } = require('./services/adminService');
const { createPhotoService } = require('./services/photoService');
const { createHistoryService } = require('./services/historyService');
const { createRatingService } = require('./services/ratingService');
const { createOperatorService } = require('./services/operatorService');
const { HttpError } = require('./utils/errors');

/**
 * Crea el manejador de peticiones HTTP.
 * Se pueden inyectar `store` y `uploadsDir` (útil para pruebas).
 */
function createApp({ store, uploadsDir } = {}) {
  const db = store || createStore(env.DB_FILE);
  const uploads = uploadsDir || env.UPLOADS_DIR;

  const notifications = createNotificationService(db);
  const photos = createPhotoService(uploads);
  const history = createHistoryService(db);
  const ratings = createRatingService(db);
  const reports = createReportService(db, { photos, notifications, history, ratings });
  const pickups = createPickupService(db, { photos, notifications, history, ratings });
  const operators = createOperatorService(db, { reports, pickups, ratings });
  const services = {
    laPaz,
    notifications,
    ratings,
    reports,
    pickups,
    operators,
    containers: createContainerService(db),
    zones: createZoneService(db),
    recyclers: createRecyclerService(db, { notifications }),
    stats: createStatsService(db),
    profile: createProfileService(db),
    auth: createAuthService(db, { notifications }),
    admin: createAdminService(db, { notifications, operators, ratings }),
  };
  const router = buildRouter(createControllers(services));

  return async function handler(req, res) {
    try {
      if (cors(req, res)) return;

      const url = new URL(req.url, 'http://localhost');
      const pathname = url.pathname;

      if (serveUploads(req, res, pathname, uploads)) return;

      const match = router.match(req.method, pathname);
      if (!match) {
        return sendJson(res, 404, { ok: false, error: { message: 'Ruta no encontrada.', details: null } });
      }
      if (match.methodNotAllowed) {
        return sendJson(res, 405, { ok: false, error: { message: 'Método no permitido.', details: null } });
      }

      // Autenticación y permisos por rol.
      let user = null;
      if (match.access !== 'public') {
        user = services.auth.authenticate(req.headers.authorization);
        if (!user) throw new HttpError(401, 'Debes iniciar sesión.');
        if (Array.isArray(match.access) && !match.access.includes(user.role)) {
          throw new HttpError(403, 'No tienes permiso para realizar esta acción.');
        }
      } else {
        // Ruta pública: la sesión es opcional. Si llega un token válido se
        // aprovecha (p. ej. el personal municipal registra ya verificado),
        // pero no es obligatorio (el reciclador puede postularse sin cuenta).
        user = services.auth.authenticate(req.headers.authorization);
      }

      // Cierres automáticos e inactividad (barato: pocas filas).
      if (user) services.reports.sweep();

      const query = Object.fromEntries(url.searchParams.entries());
      const body = ['POST', 'PATCH', 'PUT'].includes(req.method) ? await readJsonBody(req) : {};

      const result = await match.handler({ query, params: match.params, body, user });
      sendJson(res, result.status || 200, { ok: true, data: result.data });
    } catch (err) {
      handleError(res, err);
    }
  };
}

module.exports = { createApp };
