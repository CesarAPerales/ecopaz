'use strict';

const v = require('../utils/validators');
const { badRequest } = require('../utils/errors');
const { publicUser } = require('./authService');
const { ZONES } = require('./zoneService');

function createProfileService(store) {
  function get(user) {
    const d = store.data;
    return {
      ...publicUser(user),
      stats: {
        reports: d.reports.filter((r) => r.userId === user.id).length,
        pickups: d.pickups.filter((p) => p.userId === user.id).length,
        recyclers: d.recyclers.filter((r) => r.userId === user.id).length,
      },
    };
  }

  function update(user, body) {
    if (body.name !== undefined) user.name = v.requireString(body.name, 'name', { min: 2, max: 80 });
    if (body.email !== undefined) {
      const email = v.requireString(body.email, 'email', { max: 120 }).toLowerCase();
      if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email)) throw badRequest('Correo electrónico inválido.');
      const taken = store.data.users.some((u) => u.id !== user.id && u.email.toLowerCase() === email);
      if (taken) throw badRequest('Ese correo ya está en uso.');
      user.email = email;
    }
    if (body.phone !== undefined) user.phone = v.optionalString(body.phone, 'phone', 15);
    if (body.zone !== undefined) user.zone = v.requireEnum(body.zone, 'zone', ZONES.map((z) => z.name));
    store.persist();
    return get(user);
  }

  return { get, update };
}

module.exports = { createProfileService };
