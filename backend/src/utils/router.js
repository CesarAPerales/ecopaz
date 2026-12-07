'use strict';

/** Router minimalista con soporte de parámetros (/reports/:id). */
class Router {
  constructor() {
    this.routes = [];
  }

  /**
   * access: 'public' (sin login) | 'auth' (cualquier usuario) | ['admin', ...] (roles permitidos)
   */
  add(method, pattern, handler, access = 'auth') {
    const keys = [];
    const regex = new RegExp(
      '^' +
        pattern.replace(/\/:([A-Za-z0-9_]+)/g, (_, key) => {
          keys.push(key);
          return '/([^/]+)';
        }) +
        '/?$'
    );
    this.routes.push({ method, regex, keys, handler, access });
    return this;
  }

  get(p, h, a) { return this.add('GET', p, h, a); }
  post(p, h, a) { return this.add('POST', p, h, a); }
  patch(p, h, a) { return this.add('PATCH', p, h, a); }
  delete(p, h, a) { return this.add('DELETE', p, h, a); }

  /** Devuelve { handler, params } | { methodNotAllowed: true } | null */
  match(method, pathname) {
    let pathMatched = false;
    for (const route of this.routes) {
      const m = route.regex.exec(pathname);
      if (!m) continue;
      pathMatched = true;
      if (route.method !== method) continue;
      const params = {};
      route.keys.forEach((k, i) => (params[k] = decodeURIComponent(m[i + 1])));
      return { handler: route.handler, params, access: route.access };
    }
    return pathMatched ? { methodNotAllowed: true } : null;
  }
}

module.exports = Router;
