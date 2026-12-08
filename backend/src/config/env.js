'use strict';

const fs = require('node:fs');
const path = require('node:path');

// Carga simple de .env (sin dependencias externas).
function loadDotEnv() {
  const file = path.join(__dirname, '..', '..', '.env');
  if (!fs.existsSync(file)) return;
  for (const line of fs.readFileSync(file, 'utf8').split(/\r?\n/)) {
    const trimmed = line.trim();
    if (!trimmed || trimmed.startsWith('#')) continue;
    const idx = trimmed.indexOf('=');
    if (idx < 0) continue;
    const key = trimmed.slice(0, idx).trim();
    const value = trimmed.slice(idx + 1).trim();
    if (!(key in process.env)) process.env[key] = value;
  }
}

loadDotEnv();

// Driver de almacenamiento: 'json' (archivo, por defecto) o 'postgres' (PostgreSQL).
const DB_DRIVER = (process.env.DB_DRIVER || 'json').toLowerCase();

module.exports = Object.freeze({
  PORT: Number(process.env.PORT) || 3000,
  HOST: process.env.HOST || '0.0.0.0',
  DB_FILE: process.env.DB_FILE || path.join(__dirname, '..', 'data', 'db.json'),
  UPLOADS_DIR: process.env.UPLOADS_DIR || path.join(__dirname, '..', '..', 'uploads'),
  MAX_BODY_BYTES: 8 * 1024 * 1024,
  DB_DRIVER,
  // Conexión a PostgreSQL (se usa solo si DB_DRIVER=postgres).
  PG: {
    connectionString: process.env.DATABASE_URL || undefined,
    host: process.env.PGHOST || 'localhost',
    port: Number(process.env.PGPORT) || 5432,
    user: process.env.PGUSER || 'postgres',
    password: process.env.PGPASSWORD || '',
    database: process.env.PGDATABASE || 'ecopaz',
  },
});
