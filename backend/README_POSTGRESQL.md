# EcoPaz — Usar PostgreSQL (pgAdmin)

Por defecto el backend guarda en un archivo JSON. Si querés que guarde en una
**base de datos PostgreSQL** que ves y administrás en **pgAdmin**, seguí estos pasos.
El backend **crea las tablas y carga los datos de ejemplo solo** la primera vez.

## 1) Instalar PostgreSQL + pgAdmin

Descargá el instalador oficial: https://www.postgresql.org/download/windows/
(Trae PostgreSQL y pgAdmin juntos.)

Durante la instalación te va a pedir una **contraseña para el usuario `postgres`**.
Anotala, la vas a necesitar. Dejá el puerto en **5432**.

## 2) Crear la base de datos en pgAdmin

1. Abrí **pgAdmin** y conectate al servidor local (te pide la contraseña del paso 1).
2. En el árbol de la izquierda: clic derecho en **Databases** → **Create** → **Database…**
3. En **Database** escribí: **`ecopaz`** → **Save**.

(No hace falta crear tablas a mano; el backend las crea solo.)

## 3) Configurar el backend

En la carpeta `backend`, copiá el archivo `.env.example` como **`.env`** y editalo así:

```
DB_DRIVER=postgres
PGHOST=localhost
PGPORT=5432
PGUSER=postgres
PGPASSWORD=TU_CONTRASEÑA   <-- la que pusiste al instalar PostgreSQL
PGDATABASE=ecopaz
```

## 4) Iniciar el backend

```bash
cd backend
npm install
npm start
```

Si todo está bien vas a ver:
```
🗄️  Usando PostgreSQL (ecopaz)
🌿 EcoPaz API escuchando en http://0.0.0.0:3000
```

## 5) Ver los datos en pgAdmin

1. En pgAdmin, clic derecho en la base `ecopaz` → **Refresh**.
2. Abrí: **ecopaz → Schemas → public → Tables**.
3. Vas a ver las tablas: `users`, `reports`, `containers`, `recyclers`,
   `pickups`, `ratings`, `notifications`, `history`, etc.
4. Clic derecho en una tabla (ej. `users`) → **View/Edit Data** → **All Rows**.

A partir de ahí, **todo lo que hagas en la app se guarda en PostgreSQL**
(crear un reporte, una recolección, etc. aparecen en las tablas).

## Volver al modo archivo (JSON)

Si alguna vez querés volver al modo sin base de datos, en el `.env` poné:
```
DB_DRIVER=json
```

## Notas

- El archivo `schema.sql` tiene la definición de las tablas, por si querés
  crearlas a mano o incluirlas en tu informe.
- Las tablas se crean vacías y se siembran solo si la base está vacía. Si borrás
  filas en pgAdmin, el backend no las vuelve a crear (salvo que la base quede sin
  usuarios, en cuyo caso vuelve a sembrar al reiniciar).
- Cuentas de prueba: `admin@ecopaz.bo` / `Admin123!`, `operador@ecopaz.bo` /
  `Operador123!`, `vecino@ecopaz.bo` / `Vecino123!`.
