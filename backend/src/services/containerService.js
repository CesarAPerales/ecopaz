'use strict';

const { distanceMeters } = require('../utils/geo');
const v = require('../utils/validators');
const { badRequest } = require('../utils/errors');

function createContainerService(store) {
  function withDistance(lat, lng) {
    return store.data.containers
      .map((c) => ({ ...c, distanceMeters: Math.round(distanceMeters(lat, lng, c.lat, c.lng)) }))
      .sort((a, b) => a.distanceMeters - b.distanceMeters);
  }

  function list(query = {}) {
    const type = query.type;
    let items = store.data.containers;
    if (type) items = items.filter((c) => c.types.includes(type));
    if (query.lat !== undefined && query.lng !== undefined) {
      const lat = v.requireNumber(query.lat, 'lat');
      const lng = v.requireNumber(query.lng, 'lng');
      const sorted = withDistance(lat, lng).filter((c) => !type || c.types.includes(type));
      const radius = query.radius !== undefined ? v.requireNumber(query.radius, 'radius') : null;
      return radius ? sorted.filter((c) => c.distanceMeters <= radius) : sorted;
    }
    return items;
  }

  function nearest(query) {
    if (query.lat === undefined || query.lng === undefined) {
      throw badRequest('Debes enviar lat y lng.');
    }
    const lat = v.requireNumber(query.lat, 'lat');
    const lng = v.requireNumber(query.lng, 'lng');
    const sorted = withDistance(lat, lng).filter((c) => !query.type || c.types.includes(query.type));
    return sorted[0] || null;
  }

  return { list, nearest };
}

module.exports = { createContainerService };
