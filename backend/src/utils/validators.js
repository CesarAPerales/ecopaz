'use strict';

const { badRequest } = require('./errors');
const { isInsideLaPaz } = require('./geo');

function requireString(value, field, { min = 1, max = 500 } = {}) {
  if (typeof value !== 'string' || value.trim().length < min) {
    throw badRequest(`El campo "${field}" es obligatorio.`);
  }
  if (value.trim().length > max) {
    throw badRequest(`El campo "${field}" no puede superar ${max} caracteres.`);
  }
  return value.trim();
}

function optionalString(value, field, max = 1000) {
  if (value === undefined || value === null || value === '') return '';
  if (typeof value !== 'string') throw badRequest(`El campo "${field}" debe ser texto.`);
  if (value.length > max) throw badRequest(`El campo "${field}" no puede superar ${max} caracteres.`);
  return value.trim();
}

function requireNumber(value, field) {
  const n = typeof value === 'string' ? Number(value) : value;
  if (typeof n !== 'number' || !Number.isFinite(n)) {
    throw badRequest(`El campo "${field}" debe ser un número válido.`);
  }
  return n;
}

function requireEnum(value, field, allowed) {
  if (!allowed.includes(value)) {
    throw badRequest(`El campo "${field}" debe ser uno de: ${allowed.join(', ')}.`);
  }
  return value;
}

/** Valida lat/lng y que estén dentro de La Paz. */
function requireLaPazLocation(lat, lng) {
  const la = requireNumber(lat, 'lat');
  const ln = requireNumber(lng, 'lng');
  if (la < -90 || la > 90 || ln < -180 || ln > 180) {
    throw badRequest('Coordenadas fuera de rango.');
  }
  if (!isInsideLaPaz(la, ln)) {
    throw badRequest('Solo se permiten reportes dentro de la ciudad de La Paz.', {
      code: 'OUTSIDE_LA_PAZ',
    });
  }
  return { lat: la, lng: ln };
}

/** Motivo obligatorio (mínimo de caracteres definido en las reglas). */
function requireReason(value, field = 'reason') {
  const { MIN_REASON_LENGTH } = require('../config/rules');
  const text = typeof value === 'string' ? value.trim() : '';
  if (text.length < MIN_REASON_LENGTH) {
    throw badRequest(`Escribe un motivo de al menos ${MIN_REASON_LENGTH} caracteres.`);
  }
  if (text.length > 300) throw badRequest(`El campo "${field}" no puede superar 300 caracteres.`);
  return text;
}

module.exports = {
  requireReason,
  requireString,
  optionalString,
  requireNumber,
  requireEnum,
  requireLaPazLocation,
};
