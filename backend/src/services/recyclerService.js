'use strict';

const v = require('../utils/validators');
const { badRequest, notFound, conflict } = require('../utils/errors');
const { ZONES } = require('./zoneService');

const MATERIALS = ['plastico', 'vidrio', 'papel', 'metal', 'organico'];

/**
 * Los recicladores que registra un vecino quedan "pendientes" hasta que un
 * operador o admin los aprueba. El directorio público solo muestra aprobados
 * (así no se publican teléfonos sin verificar).
 */
function createRecyclerService(store, { notifications }) {
  const isStaff = (u) => !!u && (u.role === 'operador' || u.role === 'admin');

  /**
   * Vista del reciclador. El carnet (CI) es dato privado: SOLO lo ve el personal
   * municipal cuando revisa la postulación. El directorio público nunca lo expone.
   */
  function present(r, viewer) {
    const mine = (store.data.recyclerRatings || []).filter((x) => x.recyclerId === r.id);
    const out = {
      id: r.id,
      userId: r.userId || null,
      name: r.name,
      phone: r.phone,
      materials: r.materials,
      zone: r.zone,
      status: r.status,
      experience: r.experience || '',
      ratingCount: mine.length,
      ratingAverage: mine.length
        ? Math.round((mine.reduce((a, x) => a + x.stars, 0) / mine.length) * 10) / 10
        : null,
      createdAt: r.createdAt,
    };
    if (isStaff(viewer)) out.ci = r.ci || '';
    if (viewer) {
      const own = mine.find((x) => x.raterId === viewer.id);
      if (own) out.myStars = own.stars;
    }
    return out;
  }

  /** El vecino califica a un reciclador aprobado (1 a 5 estrellas). Una por vecino. */
  function rate(id, body, user) {
    const r = store.data.recyclers.find((x) => x.id === id);
    if (!r) throw notFound('Reciclador no encontrado');
    if (r.status !== 'aprobado') throw conflict('Solo puedes calificar a recicladores aprobados.');
    const stars = Number(body.stars);
    if (!Number.isInteger(stars) || stars < 1 || stars > 5) {
      throw badRequest('Las estrellas deben ser un número entero de 1 a 5.');
    }
    const comment = v.optionalString(body.comment, 'comment', 300);
    store.data.recyclerRatings = store.data.recyclerRatings || [];
    const existing = store.data.recyclerRatings.find(
      (x) => x.recyclerId === id && x.raterId === user.id
    );
    if (existing) {
      existing.stars = stars;
      existing.comment = comment;
      existing.updatedAt = new Date().toISOString();
    } else {
      store.data.recyclerRatings.push({
        id: store.nextId('recyclerRating', 'rr'),
        recyclerId: id,
        raterId: user.id,
        stars,
        comment,
        createdAt: new Date().toISOString(),
      });
    }
    store.persist();
    return present(r, user);
  }

  function list(viewer, query = {}) {
    let items = [...store.data.recyclers];
    if (!isStaff(viewer)) {
      items = items.filter((r) => r.status === 'aprobado' || r.userId === viewer.id);
    } else if (query.status) {
      items = items.filter((r) => r.status === query.status);
    }
    return items
      .sort((a, b) => b.createdAt.localeCompare(a.createdAt))
      .map((r) => present(r, viewer));
  }

  /**
   * Postulación de un reciclador. Puede llegar sin sesión (el propio reciclador
   * se postula) o de un usuario con sesión. Siempre entra como "pendiente" de
   * verificación, salvo que la cargue el personal municipal (ya verificada).
   */
  function create(body, user = null) {
    const name = v.requireString(body.name, 'name', { min: 2, max: 100 });
    const phone = v.requireString(body.phone, 'phone', { min: 7, max: 15 });
    if (!/^[0-9+\s-]+$/.test(phone)) throw badRequest('El teléfono solo puede contener números.');
    const ci = v.requireString(body.ci, 'ci', { min: 5, max: 20 });
    if (!/^[0-9A-Za-z-]+$/.test(ci)) throw badRequest('El carnet (CI) solo puede contener números y letras.');
    const experience = v.optionalString(body.experience, 'experience', 300);
    if (!Array.isArray(body.materials) || body.materials.length === 0) {
      throw badRequest('Selecciona al menos un material.');
    }
    const materials = [...new Set(body.materials)];
    materials.forEach((m) => v.requireEnum(m, 'materials', MATERIALS));
    const zone = v.requireEnum(body.zone, 'zone', ZONES.map((z) => z.name));

    // Solo el admin puede cargar un reciclador ya verificado; cualquier otra
    // postulación (del propio reciclador o de un vecino) entra como "pendiente".
    const preapproved = !!user && user.role === 'admin';
    const recycler = {
      id: store.nextId('recycler', 'rc'),
      userId: user ? user.id : null,
      name,
      phone,
      ci,
      experience,
      materials,
      zone,
      status: preapproved ? 'aprobado' : 'pendiente',
      createdAt: new Date().toISOString(),
    };
    store.data.recyclers.push(recycler);
    if (user) {
      notifications.add(
        user.id,
        preapproved ? 'Reciclador registrado' : 'Postulación enviada',
        preapproved
          ? `${name} ya forma parte de la red de recicladores.`
          : `La postulación de ${name} será revisada por el administrador antes de publicarse.`
      );
    }
    store.persist();
    return present(recycler, user);
  }

  /** Operador o admin verifican (aprueban o rechazan) una postulación. */
  function setStatus(id, body, viewer = null) {
    const r = store.data.recyclers.find((x) => x.id === id);
    if (!r) throw notFound('Reciclador no encontrado');
    r.status = v.requireEnum(body.status, 'status', ['aprobado', 'rechazado']);
    notifications.add(
      r.userId,
      r.status === 'aprobado' ? 'Reciclador aprobado' : 'Reciclador rechazado',
      r.status === 'aprobado'
        ? `${r.name} ya aparece en la red de recicladores.`
        : `No pudimos verificar a ${r.name}.`
    );
    store.persist();
    return present(r, viewer);
  }

  return { list, create, setStatus, rate, present, MATERIALS };
}

module.exports = { createRecyclerService, MATERIALS };
