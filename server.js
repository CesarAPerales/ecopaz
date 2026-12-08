'use strict';

const http = require('node:http');
const { createApp } = require('./src/app');
const env = require('./src/config/env');

async function main() {
  let store;
  if (env.DB_DRIVER === 'postgres') {
    const { createPgStore } = require('./src/data/pgStore');
    store = await createPgStore(env.PG);
    console.log(`🗄️  Usando PostgreSQL (${env.PG.database})`);
  } else {
    const { createStore } = require('./src/data/store');
    store = createStore(env.DB_FILE);
    console.log('🗄️  Usando almacén JSON (db.json)');
  }

  const server = http.createServer(createApp({ store }));

  server.listen(env.PORT, env.HOST, () => {
    console.log(`🌿 EcoPaz API escuchando en http://${env.HOST}:${env.PORT}`);
  });

  for (const signal of ['SIGINT', 'SIGTERM']) {
    process.on(signal, () => {
      console.log(`\nRecibido ${signal}, cerrando servidor...`);
      server.close(() => process.exit(0));
    });
  }
}

main().catch((err) => {
  console.error('No se pudo iniciar el servidor:', err.message);
  console.error('Revisa la conexión a PostgreSQL en el archivo .env (PGHOST, PGUSER, PGPASSWORD, PGDATABASE).');
  process.exit(1);
});
