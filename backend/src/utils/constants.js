'use strict';

const QUEUE_STATUSES = ['pendiente', 'reabierto'];
const ASSIGNED_STATUSES = ['asignado', 'en_camino'];
const REPORT_STATUSES = [
  'pendiente',
  'asignado',
  'en_camino',
  'por_confirmar',
  'cerrado',
  'reabierto',
  'invalido',
  'no_resuelto',
];
const PICKUP_STATUSES = ['solicitada', 'programada', 'completada', 'cancelada'];
const RATING_TAGS = [
  'rapido',
  'amable',
  'profesional',
  'tardo_mucho',
  'no_vino',
  'dejo_sucio',
  'mal_trato',
];

module.exports = {
  QUEUE_STATUSES,
  ASSIGNED_STATUSES,
  REPORT_STATUSES,
  PICKUP_STATUSES,
  RATING_TAGS,
};
