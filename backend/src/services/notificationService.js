'use strict';

const { notFound } = require('../utils/errors');

/** Las notificaciones son privadas: cada usuario ve solo las suyas. */
function createNotificationService(store) {
  function list(userId) {
    return store.data.notifications
      .filter((n) => n.userId === userId)
      .sort((a, b) => b.createdAt.localeCompare(a.createdAt));
  }

  /** `ref` = { type: 'report' | 'pickup', id } para abrir el detalle desde la app. */
  function add(userId, title, body, ref = null) {
    if (!userId) return null;
    const n = {
      id: store.nextId('notification', 'n'),
      userId,
      title,
      body,
      refType: ref ? ref.type : null,
      refId: ref ? ref.id : null,
      read: false,
      createdAt: new Date().toISOString(),
    };
    store.data.notifications.push(n);
    return n;
  }

  function markRead(userId, id) {
    const n = store.data.notifications.find((x) => x.id === id && x.userId === userId);
    if (!n) throw notFound('Notificación no encontrada');
    n.read = true;
    store.persist();
    return n;
  }

  function markAllRead(userId) {
    store.data.notifications.filter((n) => n.userId === userId).forEach((n) => (n.read = true));
    store.persist();
    return list(userId);
  }

  return { list, add, markRead, markAllRead };
}

module.exports = { createNotificationService };
