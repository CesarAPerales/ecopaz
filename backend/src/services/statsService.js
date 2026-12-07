'use strict';

function createStatsService(store) {
  /** Progreso del proceso de reciclaje (pantalla "Proceso de reciclaje al 85%"). */
  function progress() {
    const { goalKg, recycledKg } = store.data.recycling;
    const percent = Math.max(0, Math.min(100, Math.round((recycledKg / goalKg) * 100)));
    return { percent, recycledKg, goalKg };
  }
  return { progress };
}

module.exports = { createStatsService };
