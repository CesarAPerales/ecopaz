'use strict';

class HttpError extends Error {
  constructor(status, message, details) {
    super(message);
    this.name = 'HttpError';
    this.status = status;
    this.details = details;
  }
}

const badRequest = (msg, details) => new HttpError(400, msg, details);
const notFound = (msg = 'Recurso no encontrado') => new HttpError(404, msg);
const forbidden = (msg = 'No tienes permiso para realizar esta acción.') => new HttpError(403, msg);
const conflict = (msg, details) => new HttpError(409, msg, details);

module.exports = { HttpError, badRequest, notFound, forbidden, conflict };
