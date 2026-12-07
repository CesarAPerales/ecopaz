'use strict';

/**
 * Controladores: reciben { query, params, body, user } y devuelven
 * { status?, data }. No conocen nada de HTTP crudo.
 */
function createControllers(s) {
  return {
    health: () => ({ data: { status: 'ok', service: 'ecopaz', time: new Date().toISOString() } }),

    config: () => ({ data: s.laPaz }),

    auth: {
      register: ({ body }) => ({ status: 201, data: s.auth.register(body) }),
      registerOperator: ({ body }) => ({ status: 201, data: s.auth.registerOperator(body) }),
      login: ({ body }) => ({ data: s.auth.login(body) }),
      me: ({ user }) => ({ data: s.auth.publicUser(user) }),
    },

    reports: {
      list: ({ query, user }) => ({ data: s.reports.list(query, user) }),
      mine: ({ user }) => ({ data: s.reports.mine(user) }),
      get: ({ params, user }) => ({ data: s.reports.get(params.id, user) }),
      create: ({ body, user }) => ({ status: 201, data: s.reports.create(body, user) }),
      support: ({ params, user }) => ({ data: s.reports.support(params.id, user) }),
      claim: ({ params, user }) => ({ data: s.reports.claim(params.id, user) }),
      assign: ({ params, body, user }) => ({ data: s.reports.assign(params.id, body, user) }),
      start: ({ params, user }) => ({ data: s.reports.start(params.id, user) }),
      resolve: ({ params, body, user }) => ({ data: s.reports.resolve(params.id, body, user) }),
      unresolvable: ({ params, body, user }) => ({ data: s.reports.unresolvable(params.id, body, user) }),
      invalid: ({ params, body, user }) => ({ data: s.reports.invalid(params.id, body, user) }),
      release: ({ params, user }) => ({ data: s.reports.release(params.id, user) }),
      review: ({ params, body, user }) => ({ data: s.reports.review(params.id, body, user) }),
    },

    containers: {
      list: ({ query }) => ({ data: s.containers.list(query) }),
      nearest: ({ query }) => ({ data: s.containers.nearest(query) }),
    },

    zones: {
      analysis: () => ({ data: s.zones.analyze() }),
    },

    recyclers: {
      list: ({ user, query }) => ({ data: s.recyclers.list(user, query) }),
      create: ({ body, user }) => ({ status: 201, data: s.recyclers.create(body, user) }),
      setStatus: ({ params, body, user }) => ({ data: s.recyclers.setStatus(params.id, body, user) }),
      rate: ({ params, body, user }) => ({ data: s.recyclers.rate(params.id, body, user) }),
    },

    pickups: {
      list: ({ user }) => ({ data: s.pickups.list(user) }),
      get: ({ params, user }) => ({ data: s.pickups.get(params.id, user) }),
      create: ({ body, user }) => ({ status: 201, data: s.pickups.create(body, user) }),
      claim: ({ params, body, user }) => ({ data: s.pickups.claim(params.id, body, user) }),
      assign: ({ params, body, user }) => ({ data: s.pickups.assign(params.id, body, user) }),
      complete: ({ params, body, user }) => ({ data: s.pickups.complete(params.id, body, user) }),
      cancel: ({ params, user }) => ({ data: s.pickups.cancel(params.id, user) }),
      release: ({ params, user }) => ({ data: s.pickups.release(params.id, user) }),
      review: ({ params, body, user }) => ({ data: s.pickups.review(params.id, body, user) }),
    },

    notifications: {
      list: ({ user }) => ({ data: s.notifications.list(user.id) }),
      markRead: ({ params, user }) => ({ data: s.notifications.markRead(user.id, params.id) }),
      markAllRead: ({ user }) => ({ data: s.notifications.markAllRead(user.id) }),
    },

    stats: {
      progress: () => ({ data: s.stats.progress() }),
    },

    profile: {
      get: ({ user }) => ({ data: s.profile.get(user) }),
      update: ({ user, body }) => ({ data: s.profile.update(user, body) }),
    },

    operator: {
      tasks: ({ user }) => ({ data: s.operators.tasks(user) }),
      stats: ({ user }) => ({ data: s.operators.myStats(user) }),
      appeal: ({ params, body, user }) => ({ data: s.ratings.appeal(user, params.id, body) }),
    },

    admin: {
      summary: () => ({ data: s.admin.summary() }),
      users: () => ({ data: s.admin.listUsers() }),
      updateUser: ({ params, body, user }) => ({ data: s.admin.updateUser(user, params.id, body) }),
      operatorRequests: () => ({ data: s.admin.listOperatorRequests() }),
      decideOperatorRequest: ({ params, body, user }) => ({ data: s.admin.decideOperatorRequest(user, params.id, body) }),
      operators: () => ({ data: s.admin.operators() }),
      ratings: () => ({ data: s.admin.listRatings() }),
      reviewRating: ({ params, body, user }) => ({ data: s.ratings.review(user, params.id, body) }),
    },
  };
}

module.exports = { createControllers };
