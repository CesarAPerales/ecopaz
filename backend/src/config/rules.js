'use strict';

require('./env'); // carga .env antes de leer las variables

const num = (value, fallback) => {
  const n = Number(value);
  return Number.isFinite(n) && n > 0 ? n : fallback;
};

/**
 * Reglas del flujo de atención. Se pueden ajustar con variables de entorno.
 */
module.exports = Object.freeze({
  /** Distancia máxima (m) entre el operador y el reporte para marcarlo como resuelto. */
  MAX_RESOLVE_DISTANCE_M: num(process.env.MAX_RESOLVE_DISTANCE_M, 100),
  /** DISTANCE_CHECK=off desactiva la verificación (solo para demostraciones). */
  DISTANCE_CHECK: process.env.DISTANCE_CHECK !== 'off',
  /** Horas para que el vecino confirme; pasado ese tiempo se cierra solo. */
  AUTO_CLOSE_HOURS: num(process.env.AUTO_CLOSE_HOURS, 72),
  /** Horas sin actividad tras las que una tarea vuelve a la cola. */
  ASSIGNMENT_TIMEOUT_HOURS: num(process.env.ASSIGNMENT_TIMEOUT_HOURS, 48),
  /** Radio (m) para detectar reportes duplicados. */
  DUPLICATE_RADIUS_M: 30,
  MIN_REASON_LENGTH: 5,
});
