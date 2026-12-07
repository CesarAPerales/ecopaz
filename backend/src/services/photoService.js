'use strict';

const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const { badRequest } = require('../utils/errors');

const MAX_PHOTO_BYTES = 5 * 1024 * 1024;
const MIME_EXT = { 'image/jpeg': 'jpg', 'image/jpg': 'jpg', 'image/png': 'png', 'image/webp': 'webp' };

/** Guarda fotos recibidas en base64 y devuelve su ruta pública (/uploads/...). */
function createPhotoService(uploadsDir) {
  function save(photoBase64) {
    if (!photoBase64) return null;
    if (typeof photoBase64 !== 'string') throw badRequest('La foto debe enviarse en base64.');

    let mime = 'image/jpeg';
    let raw = photoBase64;
    const m = /^data:([\w/+.-]+);base64,(.*)$/s.exec(photoBase64);
    if (m) {
      mime = m[1].toLowerCase();
      raw = m[2];
    }
    const ext = MIME_EXT[mime];
    if (!ext) throw badRequest('Formato de imagen no soportado (usa JPG, PNG o WEBP).');

    const buffer = Buffer.from(raw, 'base64');
    if (buffer.length === 0) throw badRequest('La foto está vacía o es inválida.');
    if (buffer.length > MAX_PHOTO_BYTES) throw badRequest('La foto supera los 5 MB.');

    fs.mkdirSync(uploadsDir, { recursive: true });
    const fileName = `${crypto.randomUUID()}.${ext}`;
    fs.writeFileSync(path.join(uploadsDir, fileName), buffer);
    return `/uploads/${fileName}`;
  }

  return { save };
}

module.exports = { createPhotoService };
