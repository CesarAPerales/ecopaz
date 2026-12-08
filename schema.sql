-- EcoPaz - Esquema de base de datos (PostgreSQL).
-- El backend crea estas tablas solo al arrancar; este archivo sirve de referencia.

-- Metadatos del sistema
CREATE TABLE IF NOT EXISTS app_meta (
    id         INTEGER PRIMARY KEY,
    secret     TEXT,
    counters   JSONB,
    recycling  JSONB
);

-- Usuarios (vecinos, operadores, administrador)
CREATE TABLE IF NOT EXISTS users (
    id             TEXT PRIMARY KEY,
    name           TEXT,
    email          TEXT,
    role           TEXT,            -- 'vecino' | 'operador' | 'admin'
    phone          TEXT,
    zone           TEXT,
    zones          JSONB,           -- zonas asignadas a un operador
    active         BOOLEAN,
    password_hash  TEXT,
    operator_app   JSONB,           -- postulación a operador (si existe)
    created_at     TEXT,
    extra          JSONB
);

-- Contenedores de reciclaje
CREATE TABLE IF NOT EXISTS containers (
    id       TEXT PRIMARY KEY,
    name     TEXT,
    types    JSONB,                 -- materiales que admite
    lat      DOUBLE PRECISION,
    lng      DOUBLE PRECISION,
    address  TEXT,
    extra    JSONB
);

-- Reportes de basura
CREATE TABLE IF NOT EXISTS reports (
    id              TEXT PRIMARY KEY,
    user_id         TEXT,           -- quién reportó (users.id)
    reporter_role   TEXT,
    category        TEXT,
    description     TEXT,
    lat             DOUBLE PRECISION,
    lng             DOUBLE PRECISION,
    address         TEXT,
    zone            TEXT,
    photo_url       TEXT,
    status          TEXT,
    assignee_id     TEXT,           -- operador asignado (users.id)
    assigned_at     TEXT,
    supports        JSONB,          -- apoyos de otros vecinos
    reopened_count  INTEGER,
    resolved_by     TEXT,
    resolved_at     TEXT,
    confirmed_at    TEXT,
    auto_closed     BOOLEAN,
    kg_counted      BOOLEAN,
    created_at      TEXT,
    updated_at      TEXT,
    extra           JSONB
);

-- Recicladores (directorio)
CREATE TABLE IF NOT EXISTS recyclers (
    id          TEXT PRIMARY KEY,
    user_id     TEXT,
    name        TEXT,
    phone       TEXT,
    materials   JSONB,
    zone        TEXT,
    status      TEXT,
    created_at  TEXT,
    extra       JSONB
);

-- Solicitudes de recolección
CREATE TABLE IF NOT EXISTS pickups (
    id             TEXT PRIMARY KEY,
    user_id        TEXT,
    address        TEXT,
    lat            DOUBLE PRECISION,
    lng            DOUBLE PRECISION,
    zone           TEXT,
    materials      JSONB,
    notes          TEXT,
    status         TEXT,
    assignee_id    TEXT,
    scheduled_for  TEXT,
    created_at     TEXT,
    updated_at     TEXT,
    extra          JSONB
);

-- Calificaciones del servicio (a operadores)
CREATE TABLE IF NOT EXISTS ratings (
    id           TEXT PRIMARY KEY,
    entity_type  TEXT,
    entity_id    TEXT,
    rater_id     TEXT,
    operator_id  TEXT,
    stars        INTEGER,
    tags         JSONB,
    comment      TEXT,
    appeal       JSONB,
    reviewed     BOOLEAN,
    admin_note   TEXT,
    created_at   TEXT,
    extra        JSONB
);

-- Calificaciones a recicladores
CREATE TABLE IF NOT EXISTS recycler_ratings (
    id           TEXT PRIMARY KEY,
    recycler_id  TEXT,
    rater_id     TEXT,
    stars        INTEGER,
    comment      TEXT,
    created_at   TEXT,
    extra        JSONB
);

-- Notificaciones
CREATE TABLE IF NOT EXISTS notifications (
    id          TEXT PRIMARY KEY,
    user_id     TEXT,
    title       TEXT,
    body        TEXT,
    ref_type    TEXT,
    ref_id      TEXT,
    read        BOOLEAN,
    created_at  TEXT,
    extra       JSONB
);

-- Historial de acciones (auditoría de reportes y recolecciones)
CREATE TABLE IF NOT EXISTS history (
    id           TEXT PRIMARY KEY,
    entity       TEXT,
    entity_id    TEXT,
    actor_id     TEXT,
    actor_name   TEXT,
    actor_role   TEXT,
    action       TEXT,
    from_status  TEXT,
    to_status    TEXT,
    note         TEXT,
    meta         JSONB,
    created_at   TEXT,
    extra        JSONB
);
