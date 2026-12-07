'use strict';

/**
 * Límites geográficos de la ciudad de La Paz (Bolivia).
 * Los reportes de basura SOLO se aceptan dentro de esta zona.
 */
module.exports = Object.freeze({
  name: 'La Paz',
  center: { lat: -16.4955, lng: -68.1336 },
  bounds: {
    south: -16.6,
    north: -16.42,
    west: -68.22,
    east: -68.08,
  },
});
