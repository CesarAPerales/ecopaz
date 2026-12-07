# 🌿 EcoPaz

App móvil (Flutter) + API (Node.js) para la **gestión de residuos en La Paz, Bolivia**.
Basada en los mockups de `docs/mockups/`.

| Pantalla | Qué hace |
|---|---|
| **Splash** | Bienvenida con logo y animación; recupera tu sesión guardada. |
| **Login** | Ingresar o crear cuenta (las cuentas nuevas son *Vecino*). |
| **Inicio** | 4 accesos: punto de reciclaje más cercano · reportar basura · registrar recicladores · solicitar recolección. |
| **Mapa** | OpenStreetMap (gratis, sin API key) limitado a La Paz. *Ubicar contenedores* y *Analizar zonas* (reportes de basura + nivel por macrodistrito). |
| **Reciclaje** (botón central) | Logo animado con residuos flotando y barra "Proceso de reciclaje al 85%". |
| **Notificaciones** | Lista de avisos, marcar como leídos, contador en la barra. |
| **Perfil** | Datos, rol, estadísticas, edición y cerrar sesión. Según tu rol, accesos de gestión. |

> 📍 **Los reportes de basura solo se aceptan dentro de La Paz.** Se valida en 3 niveles:
> el mapa no deja mover la cámara fuera de la ciudad, la app rechaza puntos externos y
> el backend responde `400 OUTSIDE_LA_PAZ` si llega una coordenada fuera de los límites.

---

## 👥 Roles y flujo

Cada rol tiene un trabajo distinto y su propio inicio (el detalle completo está en [`docs/FLUJO.md`](docs/FLUJO.md)):

| Rol | Su inicio | Qué hace |
|---|---|---|
| **Vecino** | 4 accesos + "Mis reportes" | Reporta basura (con aviso de duplicados), pide recolecciones, **confirma y califica** el trabajo. |
| **Operador** | "Mis tareas" / "Disponibles" | Toma tareas **de sus zonas**, avanza el estado y resuelve con **foto + estar a <100 m**. Ve su desempeño. |
| **Admin** | Panel con resumen | Asigna y reasigna, invalida, gestiona usuarios/zonas/recicladores y revisa **calificaciones y desempeño**. |

El operador no puede cerrar casos solo: propone "resuelto", **cierra el vecino** (o se cierra solo a las 72 h) y
el progreso global solo suma cuando el reporte queda cerrado.

**Cuentas de demostración** (se crean solas; ⚠️ cámbialas antes de publicar):

| Rol | Correo | Contraseña |
|---|---|---|
| Admin | `admin@ecopaz.bo` | `Admin123!` |
| Operador (todas las zonas) | `operador@ecopaz.bo` | `Operador123!` |
| Operador (Sur, Mallasa, San Antonio) | `operador2@ecopaz.bo` | `Operador123!` |
| Vecino | `vecino@ecopaz.bo` | `Vecino123!` |

En modo desarrollo, la pantalla de login muestra botones para rellenar las cuentas principales.

### 🧪 Cómo probar el flujo completo (demo de 5 minutos)

1. Entra como **Vecino** → *Reporta basura* → elige tu ubicación con *Usar mi ubicación* → envía.
2. Cierra sesión y entra como **Operador** → pestaña *Disponibles* → abre el reporte → **Tomar** → **Voy en camino**.
3. **Marcar como resuelto**: toma una foto. Debes estar a menos de 100 m del reporte; para la demo, créalo
   y resuélvelo desde el mismo lugar (o inicia el backend con `DISTANCE_CHECK=off`).
4. Entra otra vez como **Vecino** → *Mis reportes* → **Confirmar y calificar** (¡prueba también "No quedó resuelto"!).
5. Entra como **Admin** → *Operadores y calificaciones* para ver el promedio, las reaperturas y quién calificó.

## 📁 Estructura

```
chuquiago_recicla/
├── backend/                     API REST (Node.js, sin dependencias externas)
│   ├── server.js                Arranque del servidor
│   ├── src/
│   │   ├── app.js               Ensambla servicios, rutas y middleware
│   │   ├── config/              env.js · laPaz.js (límites geográficos)
│   │   ├── routes/              Definición de endpoints
│   │   ├── controllers/         Reciben la petición, devuelven datos
│   │   ├── services/            Lógica de negocio (auth, reportes, zonas, admin...)
│   │   ├── middleware/          CORS · errores · archivos subidos
│   │   ├── data/                Almacén JSON + datos iniciales (seed)
│   │   └── utils/               Router, validadores, geo, HTTP
│   └── tests/api.test.js        30 pruebas automáticas
├── mobile/                      App Flutter
│   ├── lib/
│   │   ├── main.dart · app.dart
│   │   ├── core/                constants · theme · utils · widgets compartidos
│   │   ├── data/                models · services (API, ubicación)
│   │   ├── navigation/          main_shell.dart (barra inferior)
│   │   └── features/            splash · home · map · report · recyclers ·
│   │                            pickup · recycling · notifications · profile · auth ·
│   │                            reports · operator · admin · staff
│   ├── assets/images/           Logo e íconos extraídos de tus mockups
│   ├── test/                    Pruebas unitarias
│   └── tool/configure_platforms.dart   Configura Android/iOS (API key, permisos)
└── docs/                        mockups + API.md
```

---

## 🚀 Puesta en marcha

### 1) Backend

Requiere **Node.js 18 o superior**. No hay que instalar paquetes.

```bash
cd backend
npm start            # http://localhost:3000
npm test             # corre las 30 pruebas
```

Se crea `backend/src/data/db.json` automáticamente (datos de ejemplo en La Paz).
Para volver a los datos iniciales, borra ese archivo y reinicia.

### 2) App Flutter

Requiere **Flutter 3.32 o superior**.

```bash
cd mobile

# a) Genera las carpetas de la plataforma: web (Chrome), android o ios
#    (usa --platforms=web,android si quieres ambas)
flutter create --platforms=web --org bo.chuquiago --project-name chuquiago_recicla .

# b) Configura permisos (una sola vez). No necesita API key.
dart run tool/configure_platforms.dart

# c) Instala dependencias y ejecuta
flutter pub get
flutter run
```

**¿A qué dirección se conecta la app?** Por defecto a `http://10.0.2.2:3000`
(así ve el emulador de Android el `localhost` de tu PC). En otros casos:

```bash
# Teléfono real (misma red Wi-Fi que tu PC): usa la IP de tu PC
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:3000

# Simulador de iOS
flutter run --dart-define=API_BASE_URL=http://localhost:3000
```

> 💡 En el emulador la ubicación suele ser California. Para probar en La Paz:
> *Extended controls → Location* → latitud `-16.4955`, longitud `-68.1336`.
> Si la app detecta que estás fuera de La Paz, usa el centro de la ciudad como respaldo.

---

## ✅ Qué está verificado y qué no

* **Backend:** probado de verdad (30 pruebas pasan): login y roles, flujo completo de reportes y recolecciones (estados, zonas, cercanía, cierre automático, reaperturas, duplicados), calificaciones, migración de bases antiguas, reportes solo en La Paz y seguridad básica.
* **App Flutter:** el código fue escrito y revisado con cuidado, pero **no pudo compilarse en el entorno donde se generó** (no tiene Flutter instalado). Corre `flutter analyze` y `flutter test` la primera vez; si aparece algún aviso o error, pásamelo y lo corrijo.

## 🛠️ Problemas comunes

| Síntoma | Solución |
|---|---|
| Mapa en blanco/gris | Revisa tu conexión a internet (los mapas se descargan de OpenStreetMap). |
| "No se pudo conectar con el servidor" | ¿Está corriendo `npm start`? ¿Usaste la IP correcta en `API_BASE_URL`? |
| Las fuentes se ven distintas | La tipografía (Arvo) se descarga la primera vez con internet y luego queda en caché. |

## 🔭 Siguientes pasos sugeridos

Base de datos (PostgreSQL/MongoDB), panel web para el municipio,
notificaciones push (Firebase) y geocodificación inversa para autocompletar direcciones.
