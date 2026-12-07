'use strict';

const { badRequest, forbidden, notFound } = require('../utils/errors');
const v = require('../utils/validators');
const { RATING_TAGS } = require('../utils/constants');

/** Calificaciones del servicio (1 a 5 estrellas) de reportes y recolecciones. */
function createRatingService(store) {
  function create({ entityType, entityId, rater, operatorId, body }) {
    const stars = Number(body.stars);
    if (!Number.isInteger(stars) || stars < 1 || stars > 5) {
      throw badRequest('Las estrellas deben ser un número entero de 1 a 5.');
    }
    const tags = Array.isArray(body.tags) ? [...new Set(body.tags)] : [];
    tags.forEach((t) => v.requireEnum(t, 'tags', RATING_TAGS));
    const comment = v.optionalString(body.comment, 'comment', 300);
    if (stars <= 2 && comment.length < 5 && tags.length === 0) {
      throw badRequest('Con 1 o 2 estrellas cuéntanos el motivo (comentario o una etiqueta).');
    }
    const rating = {
      id: store.nextId('rating', 'rt'),
      entityType,
      entityId,
      raterId: rater.id,
      operatorId,
      stars,
      tags,
      comment,
      appeal: null,
      reviewed: false,
      adminNote: '',
      createdAt: new Date().toISOString(),
    };
    // Una sola calificación vigente por entidad: si un reporte se reabre y se
    // vuelve a calificar, la nueva reemplaza a la anterior. Evita que un mismo
    // reporte acumule varias calificaciones y que el promedio del operador
    // cuente dos veces el mismo caso.
    const prev = store.data.ratings.findIndex(
      (x) => x.entityType === entityType && x.entityId === entityId
    );
    if (prev >= 0) store.data.ratings.splice(prev, 1);
    store.data.ratings.push(rating);
    return rating;
  }

  // Devuelve la calificación más reciente de la entidad (tolera bases antiguas
  // que ya tuvieran duplicados antes de este arreglo).
  const forEntity = (entityType, entityId) =>
    [...store.data.ratings]
      .reverse()
      .find((r) => r.entityType === entityType && r.entityId === entityId) || null;

  /** Versión visible. Solo el admin ve quién calificó. */
  function present(r, viewer) {
    const out = {
      id: r.id,
      entityType: r.entityType,
      entityId: r.entityId,
      stars: r.stars,
      tags: r.tags,
      comment: r.comment,
      appeal: r.appeal,
      reviewed: r.reviewed,
      adminNote: r.adminNote,
      createdAt: r.createdAt,
    };
    if (viewer.role === 'admin') {
      const rater = store.data.users.find((u) => u.id === r.raterId);
      const op = store.data.users.find((u) => u.id === r.operatorId);
      out.raterName = rater ? rater.name : null;
      out.operatorId = r.operatorId;
      out.operatorName = op ? op.name : null;
    }
    return out;
  }

  function summarize(list) {
    const distribution = { 1: 0, 2: 0, 3: 0, 4: 0, 5: 0 };
    list.forEach((r) => (distribution[r.stars] += 1));
    const count = list.length;
    const average = count === 0 ? null : Math.round((list.reduce((a, r) => a + r.stars, 0) / count) * 10) / 10;
    const tags = {};
    list.forEach((r) => r.tags.forEach((t) => (tags[t] = (tags[t] || 0) + 1)));
    return { count, average, distribution, tags };
  }

  /** El operador explica una calificación que considera injusta. */
  function appeal(user, id, body) {
    const r = store.data.ratings.find((x) => x.id === id);
    if (!r) throw notFound('Calificación no encontrada');
    if (r.operatorId !== user.id) throw forbidden('Esta calificación no es tuya.');
    r.appeal = { text: v.requireReason(body.text, 'text'), at: new Date().toISOString() };
    store.persist();
    return present(r, user);
  }

  /** El admin marca una calificación como revisada. */
  function review(admin, id, body) {
    const r = store.data.ratings.find((x) => x.id === id);
    if (!r) throw notFound('Calificación no encontrada');
    if (body.reviewed !== undefined) {
      if (typeof body.reviewed !== 'boolean') throw badRequest('"reviewed" debe ser true o false.');
      r.reviewed = body.reviewed;
    }
    if (body.adminNote !== undefined) r.adminNote = v.optionalString(body.adminNote, 'adminNote', 300);
    store.persist();
    return present(r, admin);
  }

  return { create, forEntity, present, summarize, appeal, review, TAGS: RATING_TAGS };
}

module.exports = { createRatingService };
