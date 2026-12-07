'use strict';

const crypto = require('node:crypto');
const { hashPassword } = require('../utils/security');

/**
 * Datos iniciales (todos dentro de la ciudad de La Paz).
 *
 * ⚠️ Usuarios de DEMOSTRACIÓN. Cambia estas contraseñas antes de publicar.
 *   admin@ecopaz.bo      / Admin123!
 *   operador@ecopaz.bo   / Operador123!   (todas las zonas)
 *   operador2@ecopaz.bo  / Operador123!   (Sur, Mallasa, San Antonio)
 *   vecino@ecopaz.bo     / Vecino123!
 */
function buildSeed() {
  const now = Date.now();
  const ago = (hours) => new Date(now - hours * 3600 * 1000).toISOString();
  const ALL_ZONES = ['Centro', 'Cotahuma', 'Max Paredes', 'Periférica', 'San Antonio', 'Sur', 'Mallasa'];
  const user = (id, name, email, role, password, zone, zones = []) => ({
    id,
    name,
    email,
    role,
    phone: '',
    zone,
    zones,
    active: true,
    passwordHash: hashPassword(password),
    createdAt: ago(24 * 30),
  });

  return {
    counters: { report: 3, recycler: 2, pickup: 0, notification: 4, user: 5, history: 6, rating: 0, recyclerRating: 0 },
    secret: crypto.randomBytes(32).toString('hex'),
    users: [
      user('u1', 'Administrador', 'admin@ecopaz.bo', 'admin', 'Admin123!', 'Centro'),
      user('u2', 'Operador Municipal', 'operador@ecopaz.bo', 'operador', 'Operador123!', 'Centro', ALL_ZONES),
      user('u3', 'Vecino de La Paz', 'vecino@ecopaz.bo', 'vecino', 'Vecino123!', 'Cotahuma'),
      user('u4', 'Operador Zona Sur', 'operador2@ecopaz.bo', 'operador', 'Operador123!', 'Sur', ['Sur', 'Mallasa', 'San Antonio']),
      { ...user('u5', 'Luis Quispe', 'luis.trabajo@correo.bo', 'vecino', 'Trabajo123!', 'Cotahuma'), operatorApp: { status: 'pending', experience: '2 años recogiendo y clasificando residuos en ferias y mercados de la zona.', requestedZones: ['Cotahuma', 'Max Paredes'], createdAt: ago(1) } },
    ],
    recycling: { goalKg: 1000, recycledKg: 850 },
    containers: [
      { id: 'c1', name: 'Plaza Murillo', types: ['plastico', 'papel', 'vidrio'], lat: -16.4957, lng: -68.1336, address: 'Plaza Murillo, Centro' },
      { id: 'c2', name: 'Plaza del Estudiante', types: ['plastico', 'papel'], lat: -16.5006, lng: -68.1306, address: 'Av. 6 de Agosto, Centro' },
      { id: 'c3', name: 'Plaza Abaroa', types: ['plastico', 'vidrio', 'metal'], lat: -16.5101, lng: -68.1262, address: 'Sopocachi' },
      { id: 'c4', name: 'Estadio Hernando Siles', types: ['plastico', 'metal', 'papel'], lat: -16.5046, lng: -68.1181, address: 'Miraflores' },
      { id: 'c5', name: 'Plaza San Pedro', types: ['papel', 'vidrio'], lat: -16.5025, lng: -68.1385, address: 'San Pedro' },
      { id: 'c6', name: 'Mirador Killi Killi', types: ['plastico', 'organico'], lat: -16.49, lng: -68.1359, address: 'Killi Killi' },
      { id: 'c7', name: 'Plaza Villa Fátima', types: ['plastico', 'metal', 'papel'], lat: -16.4836, lng: -68.1228, address: 'Villa Fátima' },
      { id: 'c8', name: 'Obrajes - Av. Hernando Siles', types: ['plastico', 'vidrio', 'papel'], lat: -16.5265, lng: -68.107, address: 'Obrajes' },
      { id: 'c9', name: 'Calacoto - Av. Ballivián', types: ['plastico', 'vidrio', 'metal', 'papel'], lat: -16.5388, lng: -68.0831, address: 'Calacoto, Zona Sur' },
      { id: 'c10', name: 'Rodríguez - Gran Poder', types: ['plastico', 'papel'], lat: -16.4985, lng: -68.1465, address: 'Max Paredes' },
    ],
    reports: [
      { id: 'r1', userId: 'u3', reporterRole: 'vecino', category: 'plastico', description: 'Bolsas y botellas acumuladas en la esquina.', lat: -16.4972, lng: -68.1402, address: 'Calle Illampu, Max Paredes', zone: 'Max Paredes', photoUrl: null, status: 'pendiente', assigneeId: null, assignedAt: null, supports: [], reopenedCount: 0, createdAt: ago(5), updatedAt: ago(5) },
      { id: 'r2', userId: 'u3', reporterRole: 'vecino', category: 'escombros', description: 'Escombros de construcción sobre la acera.', lat: -16.5114, lng: -68.1241, address: 'Sopocachi', zone: 'Cotahuma', photoUrl: null, status: 'asignado', assigneeId: 'u2', assignedAt: ago(18), supports: [], reopenedCount: 0, createdAt: ago(20), updatedAt: ago(18) },
      { id: 'r3', userId: 'u3', reporterRole: 'vecino', category: 'organico', description: 'Basura orgánica cerca del mercado.', lat: -16.4812, lng: -68.1236, address: 'Villa Fátima', zone: 'Periférica', photoUrl: null, status: 'cerrado', assigneeId: null, assignedAt: null, supports: [], reopenedCount: 0, resolvedBy: 'u2', resolvedAt: ago(40), confirmedAt: ago(36), autoClosed: false, kgCounted: true, createdAt: ago(60), updatedAt: ago(36) },
    ],
    recyclers: [
      { id: 'rc1', userId: 'u2', name: 'Asociación Recicladores Paceños', phone: '70000001', materials: ['plastico', 'papel'], zone: 'Centro', status: 'aprobado', createdAt: ago(100) },
      { id: 'rc2', userId: 'u2', name: 'Juan Mamani', phone: '70000002', materials: ['vidrio', 'metal'], zone: 'Sur', status: 'aprobado', createdAt: ago(80) },
    ],
    pickups: [],
    ratings: [],
    recyclerRatings: [],
    history: [
      { id: 'h1', entity: 'report', entityId: 'r1', actorId: 'u3', actorName: 'Vecino de La Paz', actorRole: 'vecino', action: 'creado', from: null, to: 'pendiente', note: '', meta: null, createdAt: ago(5) },
      { id: 'h2', entity: 'report', entityId: 'r2', actorId: 'u3', actorName: 'Vecino de La Paz', actorRole: 'vecino', action: 'creado', from: null, to: 'pendiente', note: '', meta: null, createdAt: ago(20) },
      { id: 'h3', entity: 'report', entityId: 'r2', actorId: 'u2', actorName: 'Operador Municipal', actorRole: 'operador', action: 'tomado', from: 'pendiente', to: 'asignado', note: '', meta: { operatorId: 'u2' }, createdAt: ago(18) },
      { id: 'h4', entity: 'report', entityId: 'r3', actorId: 'u3', actorName: 'Vecino de La Paz', actorRole: 'vecino', action: 'creado', from: null, to: 'pendiente', note: '', meta: null, createdAt: ago(60) },
      { id: 'h5', entity: 'report', entityId: 'r3', actorId: 'u2', actorName: 'Operador Municipal', actorRole: 'operador', action: 'resuelto', from: 'en_camino', to: 'por_confirmar', note: '', meta: { hours: 20, distanceMeters: 12 }, createdAt: ago(40) },
      { id: 'h6', entity: 'report', entityId: 'r3', actorId: 'u3', actorName: 'Vecino de La Paz', actorRole: 'vecino', action: 'confirmado', from: 'por_confirmar', to: 'cerrado', note: '', meta: null, createdAt: ago(36) },
    ],
    notifications: [
      { id: 'n1', userId: 'u3', title: 'Reporte en proceso', body: 'Tu reporte en Sopocachi ya fue asignado a una cuadrilla.', refType: 'report', refId: 'r2', read: false, createdAt: ago(2) },
      { id: 'n2', userId: 'u3', title: 'Nuevo contenedor', body: 'Se instaló un contenedor en Plaza Abaroa.', read: false, createdAt: ago(10) },
      { id: 'n3', userId: 'u3', title: 'Recolección programada', body: 'El camión recolector pasará mañana por tu zona.', read: true, createdAt: ago(30) },
      { id: 'n4', userId: 'u3', title: '¡Gracias por reciclar!', body: 'La ciudad ya alcanzó el 85% de su meta mensual.', read: true, createdAt: ago(48) },
    ],
  };
}

module.exports = { buildSeed };
