'use strict';

const fs = require('node:fs');
const path = require('node:path');

const MIME = { '.jpg': 'image/jpeg', '.png': 'image/png', '.webp': 'image/webp' };

/** Sirve /uploads/<archivo>. Devuelve true si manejó la petición. */
function serveUploads(req, res, pathname, uploadsDir) {
  if (req.method !== 'GET' || !pathname.startsWith('/uploads/')) return false;
  const name = pathname.slice('/uploads/'.length);
  // Solo nombres seguros generados por el servidor (uuid.ext): evita path traversal.
  if (!/^[0-9a-f-]{36}\.(jpg|png|webp)$/.test(name)) {
    res.writeHead(404);
    res.end();
    return true;
  }
  const file = path.join(uploadsDir, name);
  if (!fs.existsSync(file)) {
    res.writeHead(404);
    res.end();
    return true;
  }
  res.writeHead(200, {
    'Content-Type': MIME[path.extname(name)] || 'application/octet-stream',
    'Cache-Control': 'public, max-age=86400',
  });
  fs.createReadStream(file).pipe(res);
  return true;
}

module.exports = { serveUploads };
