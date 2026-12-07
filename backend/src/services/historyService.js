'use strict';

const ROLE_LABEL = { vecino: 'Vecino', operador: 'Operador', admin: 'Administrador', sistema: 'Sistema' };

/** Historial de cambios (auditoría). Nunca se borra. */
function createHistoryService(store) {
  /** Agrega una entrada. Quien la llama se encarga de `store.persist()`. */
  function add({ entity, entityId, actor = null, action, from = null, to = null, note = '', meta = null }) {
    const entry = {
      id: store.nextId('history', 'h'),
      entity,
      entityId,
      actorId: actor ? actor.id : null,
      actorName: actor ? actor.name : 'Sistema',
      actorRole: actor ? actor.role : 'sistema',
      action,
      from,
      to,
      note,
      meta,
      createdAt: new Date().toISOString(),
    };
    store.data.history.push(entry);
    return entry;
  }

  const list = (entity, entityId) =>
    store.data.history.filter((h) => h.entity === entity && h.entityId === entityId);

  /**
   * Versión para mostrar. El personal municipal ve nombres; el vecino solo
   * ve el rol (para no exponer a los operadores).
   */
  function present(entries, viewer) {
    const staff = viewer.role === 'operador' || viewer.role === 'admin';
    return entries.map((h) => ({
      id: h.id,
      action: h.action,
      from: h.from,
      to: h.to,
      note: h.note,
      actorRole: h.actorRole,
      actorName: staff ? h.actorName : ROLE_LABEL[h.actorRole] || 'Sistema',
      createdAt: h.createdAt,
    }));
  }

  return { add, list, present };
}

module.exports = { createHistoryService };
