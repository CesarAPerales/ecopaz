'use strict';

const { HttpError } = require('../utils/errors');
const { sendJson } = require('../utils/http');

function handleError(res, err) {
  if (err instanceof HttpError) {
    return sendJson(res, err.status, {
      ok: false,
      error: { message: err.message, details: err.details || null },
    });
  }
  console.error('[ERROR]', err);
  return sendJson(res, 500, { ok: false, error: { message: 'Error interno del servidor.', details: null } });
}

module.exports = { handleError };
