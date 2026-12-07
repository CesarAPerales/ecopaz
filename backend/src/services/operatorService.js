'use strict';

const HOUR = 3600 * 1000;

/** Tareas y desempeño de los operadores. */
function createOperatorService(store, { reports, pickups, ratings }) {
  function tasks(operator) {
    const zones = operator.zones || [];
    const d = store.data;

    const mineReports = d.reports
      .filter((r) => r.assigneeId === operator.id && ['asignado', 'en_camino'].includes(r.status))
      .sort(reports.byPriority);
    const availableReports = d.reports
      .filter((r) => ['pendiente', 'reabierto'].includes(r.status) && zones.includes(r.zone) && r.userId !== operator.id)
      .sort(reports.byPriority);
    const minePickups = d.pickups
      .filter((p) => p.assigneeId === operator.id && p.status === 'programada')
      .sort((a, b) => (a.scheduledFor || '').localeCompare(b.scheduledFor || ''));
    const availablePickups = d.pickups
      .filter((p) => p.status === 'solicitada' && zones.includes(p.zone))
      .sort((a, b) => a.createdAt.localeCompare(b.createdAt));

    return {
      zones,
      reports: {
        mine: mineReports.map((r) => reports.present(r, operator)),
        available: availableReports.map((r) => reports.present(r, operator)),
      },
      pickups: {
        mine: minePickups.map((p) => pickups.present(p, operator)),
        available: availablePickups.map((p) => pickups.present(p, operator)),
      },
    };
  }

  /** Métricas de un operador (las usa él mismo y el admin). */
  function statsFor(operator) {
    const d = store.data;
    const mine = d.ratings.filter((r) => r.operatorId === operator.id);
    const rating = ratings.summarize(mine);

    const done = d.history.filter(
      (h) => h.actorId === operator.id && (h.action === 'resuelto' || h.action === 'completada') && h.meta
    );
    const reopened = d.history.filter(
      (h) => h.action === 'reabierto' && h.meta && h.meta.operatorId === operator.id
    ).length;
    const hours = done.map((h) => h.meta.hours).filter((x) => typeof x === 'number');
    const avgResolutionHours = hours.length
      ? Math.round((hours.reduce((a, b) => a + b, 0) / hours.length) * 10) / 10
      : null;
    const since = Date.now() - 24 * HOUR;

    return {
      operatorId: operator.id,
      name: operator.name,
      zones: operator.zones || [],
      active: operator.active !== false,
      resolved: done.length,
      resolvedLast24h: done.filter((h) => Date.parse(h.createdAt) >= since).length,
      reopened,
      reopenRate: done.length ? Math.round((reopened / done.length) * 100) : 0,
      avgResolutionHours,
      activeTasks:
        d.reports.filter((r) => r.assigneeId === operator.id && ['asignado', 'en_camino'].includes(r.status)).length +
        d.pickups.filter((p) => p.assigneeId === operator.id && p.status === 'programada').length,
      rating,
    };
  }

  /** Lo que ve el propio operador: promedios y comentarios SIN el nombre de quien calificó. */
  function myStats(operator) {
    const recent = store.data.ratings
      .filter((r) => r.operatorId === operator.id)
      .sort((a, b) => b.createdAt.localeCompare(a.createdAt))
      .slice(0, 20)
      .map((r) => ratings.present(r, operator));
    return { ...statsFor(operator), recent };
  }

  function overview() {
    return store.data.users
      .filter((u) => u.role === 'operador')
      .map(statsFor)
      .sort((a, b) => (b.rating.average || 0) - (a.rating.average || 0));
  }

  return { tasks, statsFor, myStats, overview };
}

module.exports = { createOperatorService };
