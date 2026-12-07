'use strict';

const { HttpError, badRequest } = require('../utils/errors');
const { hashPassword, verifyPassword, signToken, verifyToken } = require('../utils/security');
const v = require('../utils/validators');
const { ZONES } = require('./zoneService');

const ROLES = ['vecino', 'operador', 'admin'];
const EMAIL_RE = /^[^@\s]+@[^@\s]+\.[^@\s]+$/;
const MAX_FAILS = 5;
const LOCK_MS = 5 * 60 * 1000;

function publicUser(u) {
  return {
    id: u.id,
    name: u.name,
    email: u.email,
    role: u.role,
    phone: u.phone || '',
    zone: u.zone || '',
    zones: u.zones || [],
    active: u.active !== false,
    operatorApp: u.operatorApp || null,
    createdAt: u.createdAt,
  };
}

function createAuthService(store, { notifications }) {
  const failures = new Map(); // email -> { count, lockedUntil }

  const findByEmail = (email) =>
    store.data.users.find((u) => u.email.toLowerCase() === email.toLowerCase());

  const issue = (user) => ({
    token: signToken({ sub: user.id, role: user.role }, store.data.secret),
    user: publicUser(user),
  });

  function checkLock(email) {
    const f = failures.get(email);
    if (f && f.lockedUntil && f.lockedUntil > Date.now()) {
      throw new HttpError(429, 'Demasiados intentos fallidos. Espera 5 minutos e inténtalo de nuevo.');
    }
  }

  function registerFailure(email) {
    const f = failures.get(email) || { count: 0, lockedUntil: 0 };
    f.count += 1;
    if (f.count >= MAX_FAILS) {
      f.lockedUntil = Date.now() + LOCK_MS;
      f.count = 0;
    }
    failures.set(email, f);
  }

  /** Cualquiera puede registrarse, pero SIEMPRE como "vecino". */
  function register(body) {
    const name = v.requireString(body.name, 'name', { min: 2, max: 80 });
    const email = v.requireString(body.email, 'email', { max: 120 }).toLowerCase();
    if (!EMAIL_RE.test(email)) throw badRequest('Correo electrónico inválido.');
    const password = typeof body.password === 'string' ? body.password : '';
    if (password.length < 8 || password.length > 100) {
      throw badRequest('La contraseña debe tener entre 8 y 100 caracteres.');
    }
    if (!/[A-Za-z]/.test(password) || !/[0-9]/.test(password)) {
      throw badRequest('La contraseña debe incluir letras y números.');
    }
    if (findByEmail(email)) throw badRequest('Ya existe una cuenta con ese correo.');

    const user = {
      id: store.nextId('user', 'u'),
      name,
      email,
      role: 'vecino',
      phone: '',
      zone: 'Centro',
      zones: [],
      active: true,
      passwordHash: hashPassword(password),
      createdAt: new Date().toISOString(),
    };
    store.data.users.push(user);
    notifications.add(user.id, '¡Bienvenido a EcoPaz!', 'Ya puedes reportar basura y ubicar contenedores en La Paz.');
    store.persist();
    return issue(user);
  }

  /**
   * Postulación para ser operador (trabajador). Crea la cuenta como "vecino"
   * con una solicitud PENDIENTE; el admin la aprueba y recién ahí pasa a operador.
   * El postulante indica su experiencia y las zonas donde quiere trabajar.
   */
  function registerOperator(body) {
    const name = v.requireString(body.name, 'name', { min: 2, max: 80 });
    const email = v.requireString(body.email, 'email', { max: 120 }).toLowerCase();
    if (!EMAIL_RE.test(email)) throw badRequest('Correo electrónico inválido.');
    const password = typeof body.password === 'string' ? body.password : '';
    if (password.length < 8 || password.length > 100) {
      throw badRequest('La contraseña debe tener entre 8 y 100 caracteres.');
    }
    if (!/[A-Za-z]/.test(password) || !/[0-9]/.test(password)) {
      throw badRequest('La contraseña debe incluir letras y números.');
    }
    if (findByEmail(email)) throw badRequest('Ya existe una cuenta con ese correo.');
    const experience = v.optionalString(body.experience, 'experience', 300);
    if (!Array.isArray(body.zones) || body.zones.length === 0) {
      throw badRequest('Selecciona al menos una zona donde quieras trabajar.');
    }
    const valid = ZONES.map((z) => z.name);
    body.zones.forEach((z) => v.requireEnum(z, 'zones', valid));
    const requestedZones = [...new Set(body.zones)];

    const user = {
      id: store.nextId('user', 'u'),
      name,
      email,
      role: 'vecino',
      phone: '',
      zone: requestedZones[0],
      zones: [],
      active: true,
      passwordHash: hashPassword(password),
      operatorApp: {
        status: 'pending',
        experience,
        requestedZones,
        createdAt: new Date().toISOString(),
      },
      createdAt: new Date().toISOString(),
    };
    store.data.users.push(user);
    notifications.add(
      user.id,
      'Postulación enviada',
      'Tu solicitud para ser operador será revisada por el administrador. Mientras tanto puedes usar la app como vecino.'
    );
    store.persist();
    return issue(user);
  }

  function login(body) {
    const email = v.requireString(body.email, 'email', { max: 120 }).toLowerCase();
    const password = typeof body.password === 'string' ? body.password : '';
    checkLock(email);

    const user = findByEmail(email);
    if (!user || !verifyPassword(password, user.passwordHash)) {
      registerFailure(email);
      throw new HttpError(401, 'Correo o contraseña incorrectos.');
    }
    if (user.active === false) throw new HttpError(403, 'Tu cuenta está desactivada. Contacta al administrador.');
    failures.delete(email);
    return issue(user);
  }

  /** Devuelve el usuario dueño del token (o null). */
  function authenticate(header) {
    const m = /^Bearer\s+(.+)$/i.exec(header || '');
    if (!m) return null;
    const payload = verifyToken(m[1], store.data.secret);
    if (!payload) return null;
    const user = store.data.users.find((u) => u.id === payload.sub);
    return user && user.active !== false ? user : null;
  }

  return { register, registerOperator, login, authenticate, publicUser, ROLES };
}

module.exports = { createAuthService, publicUser, ROLES };
