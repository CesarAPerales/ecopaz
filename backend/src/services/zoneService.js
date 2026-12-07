'use strict';

const { distanceMeters } = require('../utils/geo');

/** Macrodistritos de La Paz con un centroide aproximado. */
const ZONES = [
  { name: 'Centro', lat: -16.4957, lng: -68.1336 },
  { name: 'Cotahuma', lat: -16.509, lng: -68.125 },
  { name: 'Max Paredes', lat: -16.495, lng: -68.15 },
  { name: 'Periférica', lat: -16.48, lng: -68.125 },
  { name: 'San Antonio', lat: -16.51, lng: -68.095 },
  { name: 'Sur', lat: -16.54, lng: -68.085 },
  { name: 'Mallasa', lat: -16.56, lng: -68.097 },
];

/** Devuelve el nombre del macrodistrito más cercano. */
function zoneFor(lat, lng) {
  let best = ZONES[0];
  let bestDist = Infinity;
  for (const z of ZONES) {
    const d = distanceMeters(lat, lng, z.lat, z.lng);
    if (d < bestDist) {
      best = z;
      bestDist = d;
    }
  }
  return best.name;
}

function createZoneService(store) {
  /** Análisis de zonas: reportes por macrodistrito, ordenado por pendientes. */
  function analyze() {
    const rows = ZONES.map((z) => ({
      zone: z.name,
      center: { lat: z.lat, lng: z.lng },
      total: 0,
      pending: 0,
      inProgress: 0,
      resolved: 0,
    }));
    const byName = new Map(rows.map((r) => [r.zone, r]));
    const OPEN = ['pendiente', 'reabierto', 'no_resuelto'];
    const IN_PROGRESS = ['asignado', 'en_camino'];
    const RESOLVED = ['por_confirmar', 'cerrado'];
    for (const r of store.data.reports) {
      if (r.status === 'invalido') continue; // los reportes falsos no cuentan
      const row = byName.get(r.zone) || byName.get(zoneFor(r.lat, r.lng));
      if (!row) continue;
      row.total += 1;
      if (OPEN.includes(r.status)) row.pending += 1;
      else if (IN_PROGRESS.includes(r.status)) row.inProgress += 1;
      else if (RESOLVED.includes(r.status)) row.resolved += 1;
    }
    rows.sort((a, b) => b.pending - a.pending || b.total - a.total);
    const max = Math.max(1, ...rows.map((r) => r.pending));
    return rows.map((r) => ({
      ...r,
      severity: r.pending === 0 ? 'baja' : r.pending / max > 0.66 ? 'alta' : r.pending / max > 0.33 ? 'media' : 'baja',
    }));
  }

  return { analyze, zones: () => ZONES.map((z) => ({ ...z })) };
}

module.exports = { createZoneService, zoneFor, ZONES };
