'use strict';

// Almacén respaldado en PostgreSQL. Mantiene la misma interfaz que el almacén
// JSON (data, nextId, persist), por lo que los servicios no cambian.

const { Pool } = require('pg');
const { buildSeed } = require('./seed');

// Cada tabla se define como [claveJS, columna, tipo].
const SPECS = {
  users: {
    table: 'users',
    cols: [
      ['id', 'id', 'text'], ['name', 'name', 'text'], ['email', 'email', 'text'],
      ['role', 'role', 'text'], ['phone', 'phone', 'text'], ['zone', 'zone', 'text'],
      ['zones', 'zones', 'jsonb'], ['active', 'active', 'bool'],
      ['passwordHash', 'password_hash', 'text'], ['operatorApp', 'operator_app', 'jsonb'],
      ['createdAt', 'created_at', 'text'],
    ],
  },
  containers: {
    table: 'containers',
    cols: [
      ['id', 'id', 'text'], ['name', 'name', 'text'], ['types', 'types', 'jsonb'],
      ['lat', 'lat', 'float'], ['lng', 'lng', 'float'], ['address', 'address', 'text'],
    ],
  },
  reports: {
    table: 'reports',
    cols: [
      ['id', 'id', 'text'], ['userId', 'user_id', 'text'], ['reporterRole', 'reporter_role', 'text'],
      ['category', 'category', 'text'], ['description', 'description', 'text'],
      ['lat', 'lat', 'float'], ['lng', 'lng', 'float'], ['address', 'address', 'text'],
      ['zone', 'zone', 'text'], ['photoUrl', 'photo_url', 'text'], ['status', 'status', 'text'],
      ['assigneeId', 'assignee_id', 'text'], ['assignedAt', 'assigned_at', 'text'],
      ['supports', 'supports', 'jsonb'], ['reopenedCount', 'reopened_count', 'int'],
      ['resolvedBy', 'resolved_by', 'text'], ['resolvedAt', 'resolved_at', 'text'],
      ['confirmedAt', 'confirmed_at', 'text'], ['autoClosed', 'auto_closed', 'bool'],
      ['kgCounted', 'kg_counted', 'bool'], ['createdAt', 'created_at', 'text'],
      ['updatedAt', 'updated_at', 'text'],
    ],
  },
  recyclers: {
    table: 'recyclers',
    cols: [
      ['id', 'id', 'text'], ['userId', 'user_id', 'text'], ['name', 'name', 'text'],
      ['phone', 'phone', 'text'], ['materials', 'materials', 'jsonb'], ['zone', 'zone', 'text'],
      ['status', 'status', 'text'], ['createdAt', 'created_at', 'text'],
    ],
  },
  pickups: {
    table: 'pickups',
    cols: [
      ['id', 'id', 'text'], ['userId', 'user_id', 'text'], ['address', 'address', 'text'],
      ['lat', 'lat', 'float'], ['lng', 'lng', 'float'], ['zone', 'zone', 'text'],
      ['materials', 'materials', 'jsonb'], ['notes', 'notes', 'text'], ['status', 'status', 'text'],
      ['assigneeId', 'assignee_id', 'text'], ['scheduledFor', 'scheduled_for', 'text'],
      ['createdAt', 'created_at', 'text'], ['updatedAt', 'updated_at', 'text'],
    ],
  },
  ratings: {
    table: 'ratings',
    cols: [
      ['id', 'id', 'text'], ['entityType', 'entity_type', 'text'], ['entityId', 'entity_id', 'text'],
      ['raterId', 'rater_id', 'text'], ['operatorId', 'operator_id', 'text'], ['stars', 'stars', 'int'],
      ['tags', 'tags', 'jsonb'], ['comment', 'comment', 'text'], ['appeal', 'appeal', 'jsonb'],
      ['reviewed', 'reviewed', 'bool'], ['adminNote', 'admin_note', 'text'], ['createdAt', 'created_at', 'text'],
    ],
  },
  recyclerRatings: {
    table: 'recycler_ratings',
    cols: [
      ['id', 'id', 'text'], ['recyclerId', 'recycler_id', 'text'], ['raterId', 'rater_id', 'text'],
      ['stars', 'stars', 'int'], ['comment', 'comment', 'text'], ['createdAt', 'created_at', 'text'],
    ],
  },
  notifications: {
    table: 'notifications',
    cols: [
      ['id', 'id', 'text'], ['userId', 'user_id', 'text'], ['title', 'title', 'text'],
      ['body', 'body', 'text'], ['refType', 'ref_type', 'text'], ['refId', 'ref_id', 'text'],
      ['read', 'read', 'bool'], ['createdAt', 'created_at', 'text'],
    ],
  },
  history: {
    table: 'history',
    cols: [
      ['id', 'id', 'text'], ['entity', 'entity', 'text'], ['entityId', 'entity_id', 'text'],
      ['actorId', 'actor_id', 'text'], ['actorName', 'actor_name', 'text'], ['actorRole', 'actor_role', 'text'],
      ['action', 'action', 'text'], ['from', 'from_status', 'text'], ['to', 'to_status', 'text'],
      ['note', 'note', 'text'], ['meta', 'meta', 'jsonb'], ['createdAt', 'created_at', 'text'],
    ],
  },
};

const SQL_TYPE = { text: 'TEXT', int: 'INTEGER', float: 'DOUBLE PRECISION', bool: 'BOOLEAN', jsonb: 'JSONB' };

function ddlFor(spec) {
  const lines = spec.cols.map(([, col, type], i) => {
    const sqlType = SQL_TYPE[type] || 'TEXT';
    return i === 0 ? `  "${col}" ${sqlType} PRIMARY KEY` : `  "${col}" ${sqlType}`;
  });
  lines.push('  "extra" JSONB');
  return `CREATE TABLE IF NOT EXISTS "${spec.table}" (\n${lines.join(',\n')}\n);`;
}

// Convierte un objeto en la lista de valores para el INSERT.
function toValues(obj, spec) {
  const known = new Set(spec.cols.map(([k]) => k));
  const values = spec.cols.map(([k, , type]) => {
    const v = obj[k];
    if (v === undefined) return null;
    if (type === 'jsonb') return v === null ? null : JSON.stringify(v);
    if (type === 'bool') return v === null ? null : Boolean(v);
    return v;
  });
  const extra = {};
  for (const key of Object.keys(obj)) {
    if (!known.has(key)) extra[key] = obj[key];
  }
  values.push(Object.keys(extra).length ? JSON.stringify(extra) : null);
  return values;
}

// Reconstruye el objeto a partir de una fila de la base.
function fromRow(row, spec) {
  const obj = {};
  for (const [k, col] of spec.cols) {
    let v = row[col];
    if (v === undefined) v = null;
    obj[k] = v;
  }
  if (row.extra && typeof row.extra === 'object') Object.assign(obj, row.extra);
  return obj;
}

async function createPgStore(pgConfig) {
  const pool = new Pool(pgConfig.connectionString ? { connectionString: pgConfig.connectionString } : {
    host: pgConfig.host,
    port: pgConfig.port,
    user: pgConfig.user,
    password: pgConfig.password,
    database: pgConfig.database,
  });

  // Crea las tablas si no existen.
  await pool.query(
    'CREATE TABLE IF NOT EXISTS "app_meta" ("id" INTEGER PRIMARY KEY, "secret" TEXT, "counters" JSONB, "recycling" JSONB);'
  );
  for (const key of Object.keys(SPECS)) {
    await pool.query(ddlFor(SPECS[key]));
  }

  let data = await loadAll(pool);

  // Siembra los datos de ejemplo si la base está vacía.
  if (!data || !Array.isArray(data.users) || data.users.length === 0) {
    data = buildSeed();
    await persistNow();
  }

  async function loadAll(client) {
    const out = {};
    const meta = await client.query('SELECT * FROM "app_meta" WHERE "id" = 1');
    if (meta.rows.length === 0) return null;
    out.secret = meta.rows[0].secret;
    out.counters = meta.rows[0].counters || {};
    out.recycling = meta.rows[0].recycling || { goalKg: 1000, recycledKg: 0 };
    for (const key of Object.keys(SPECS)) {
      const spec = SPECS[key];
      const res = await client.query(`SELECT * FROM "${spec.table}" ORDER BY "id"`);
      out[key] = res.rows.map((r) => fromRow(r, spec));
    }
    return out;
  }

  // Las escrituras se encolan para que no se pisen entre sí.
  let chain = Promise.resolve();
  function persist() {
    chain = chain.then(persistNow).catch((err) => {
      console.error('Error al guardar en PostgreSQL:', err.message);
    });
    return chain;
  }

  async function persistNow() {
    const client = await pool.connect();
    try {
      await client.query('BEGIN');
      await client.query('DELETE FROM "app_meta"');
      await client.query(
        'INSERT INTO "app_meta" ("id","secret","counters","recycling") VALUES (1,$1,$2,$3)',
        [data.secret, JSON.stringify(data.counters || {}), JSON.stringify(data.recycling || null)]
      );
      for (const key of Object.keys(SPECS)) {
        const spec = SPECS[key];
        await client.query(`TRUNCATE "${spec.table}"`);
        const list = Array.isArray(data[key]) ? data[key] : [];
        const colNames = [...spec.cols.map(([, c]) => `"${c}"`), '"extra"'];
        for (const item of list) {
          const values = toValues(item, spec);
          const ph = values.map((_, i) => `$${i + 1}`).join(',');
          await client.query(`INSERT INTO "${spec.table}" (${colNames.join(',')}) VALUES (${ph})`, values);
        }
      }
      await client.query('COMMIT');
    } catch (err) {
      await client.query('ROLLBACK');
      throw err;
    } finally {
      client.release();
    }
  }

  function nextId(kind, prefix) {
    data.counters[kind] = (data.counters[kind] || 0) + 1;
    return `${prefix}${data.counters[kind]}`;
  }

  return {
    get data() { return data; },
    nextId,
    persist,
    _pool: pool,
  };
}

module.exports = { createPgStore };
