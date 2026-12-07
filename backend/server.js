'use strict';

const http = require('node:http');
const { createApp } = require('./src/app');
const env = require('./src/config/env');

const server = http.createServer(createApp());

server.listen(env.PORT, env.HOST, () => {
  console.log(`🌿 EcoPaz API escuchando en http://${env.HOST}:${env.PORT}`);
});

for (const signal of ['SIGINT', 'SIGTERM']) {
  process.on(signal, () => {
    console.log(`\nRecibido ${signal}, cerrando servidor...`);
    server.close(() => process.exit(0));
  });
}
