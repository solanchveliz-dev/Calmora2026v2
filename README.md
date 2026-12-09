# Calmora 2.0 · Reconoce tu estrés. Encuentra tu calma.

App Android en **Flutter** para que estudiantes reconozcan y gestionen el estrés académico con una
pulsera inteligente (**simulada**) y herramientas de calma.

**Versión 2.0 (híbrida, offline-first):**
- **SQLite** (`sqflite`) como base local: CRUD completo, funciona sin internet.
- **Supabase** (Auth + PostgreSQL + RLS) como backend: cuenta real, verificación de correo,
  recuperación de contraseña, sincronización y recuperación de datos desde otro celular.
- **APIs REST reales**: DummyJSON (frases), YouTube Data API v3 (videos) y Jamendo (música).

> Calmora es una herramienta de apoyo al bienestar, **no un dispositivo médico**. La pulsera es
> simulada: el nivel de estrés, la batería y la conexión se generan con `Random`.

---

## 1. Requisitos

| Herramienta | Versión |
|---|---|
| Flutter | 3.27 o superior (probado para 3.4x) |
| Android | Emulador o celular con depuración USB (no se usa web) |
| Cuentas gratuitas | Supabase, Google Cloud (YouTube Data API v3), Jamendo Developer |

## 2. Configuración

### 2.1 Supabase
1. Crea un proyecto en <https://supabase.com>.
2. **SQL Editor → New query** → pega `supabase/schema.sql` → **Run**.
   Crea las tablas, relaciones, índices, triggers, políticas RLS y la función `eliminar_mi_cuenta`.
3. **Authentication → Emails → Templates**. Para que la app use **códigos** en vez de enlaces,
   agrega `{{ .Token }}` en estas plantillas:
   - *Confirm signup*: `<p>Tu código de Calmora es: <b>{{ .Token }}</b></p>`
   - *Reset Password*: `<p>Tu código para cambiar la contraseña es: <b>{{ .Token }}</b></p>`
4. **Project Settings → API**: copia la **Project URL** y la clave **anon public**.

> El correo integrado de Supabase permite pocos envíos por hora. Si sale *"Demasiados intentos"*,
> espera o configura un SMTP propio. Para pruebas rápidas puedes desactivar
> *Authentication → Sign In / Providers → Email → Confirm email*.

### 2.2 YouTube Data API v3
Google Cloud Console → crea un proyecto → **APIs y servicios → Biblioteca → YouTube Data API v3 →
Habilitar** → **Credenciales → Crear credenciales → Clave de API**.
Restringe la clave a *YouTube Data API v3*. Si además la restringes a *Apps de Android*, agrega
el SHA-1 de tu firma en `YOUTUBE_ANDROID_CERT`.

### 2.3 Jamendo
<https://devportal.jamendo.com> → *My Apps* → crea una app → copia el **Client ID**.
El uso gratuito de la API es para proyectos **no comerciales** y la música tiene licencias
Creative Commons: la app muestra el artista y el enlace de la licencia de cada pista.
Sin `JAMENDO_CLIENT_ID` (o sin internet) se usan las 6 pistas incluidas en `assets/audio`.

### 2.4 Archivo `.env`
```bash
copy .env.example .env     # Windows   (cp en macOS / Linux)
```
Completa las claves y ejecuta siempre con `--dart-define-from-file=.env`.

> **Seguridad:** todo lo que se compila dentro del APK puede extraerse; las variables de entorno
> **no** protegen claves privadas. Por eso la app solo lleva claves públicas (anon key protegida por
> RLS, API key restringida, client_id) y **nunca** la `service_role`. Para ocultar también la clave
> de YouTube existe la Edge Function `supabase/functions/youtube` (`YOUTUBE_VIA_SUPABASE=true`).
> `.env` está en `.gitignore`.

## 3. Ejecutar en Android

```bash
flutter pub get
flutter devices
flutter run --dart-define-from-file=.env
```

### Generar el APK
```bash
flutter build apk --release --dart-define-from-file=.env
# build/app/outputs/flutter-apk/app-release.apk
```

### Pruebas y análisis
```bash
flutter analyze
flutter test
```

## 4. Arquitectura

```mermaid
flowchart TB
  UI["Pantallas (lib/screens)<br/>5 pestañas: Inicio · Herramientas · Bienestar · Progreso · Perfil"]
  REPO["Repositorios (lib/repositories)"]
  SRV["Servicios (lib/services)<br/>Auth · Sync · Quotes · YouTube · Music<br/>Bracelet · Notification · Recommendation"]
  DB[("SQLite · calmora.db<br/>DatabaseHelper (singleton)<br/>+ cola_sincronizacion")]
  SB[("Supabase<br/>Auth + PostgreSQL + RLS")]
  API1["DummyJSON /quotes"]
  API2["YouTube Data API v3"]
  API3["Jamendo API v3"]

  UI --> REPO --> DB
  UI --> SRV
  SRV --> DB
  SRV -- "SyncService: subir cola / descargar cambios" --> SB
  SRV -- http --> API1
  SRV -- http --> API2
  SRV -- http --> API3
```

```
lib/
├── main.dart              Inicializa Supabase y la sincronización
├── theme.dart             Colores, Poppins/Inter, estilo iOS
├── sesion.dart            Usuario autenticado (id local + remoteId de Supabase)
├── config/env.dart        Variables --dart-define-from-file
├── db/database_helper.dart  SQLite v2: esquema, migración, CRUD y cola
├── models/                modelos.dart (v1) · bienestar.dart (nuevos + APIs)
├── repositories/          Diario, Agenda y Favoritos
├── services/              api, quotes, youtube, music, supabase, auth, sync,
│                          bracelet_simulation, notification, recommendation
├── utils/                 uuid, texto (duración ISO 8601, entidades HTML)
├── widgets/               comunes, dibujos (logo, medidor, gráficos), estados
└── screens/               52 archivos de pantallas
supabase/
├── schema.sql             Tablas, índices, RLS, triggers, eliminar_mi_cuenta()
└── functions/youtube/     Edge Function opcional (proxy de YouTube)
test/logica_test.dart      Pruebas unitarias
```

### Sincronización offline-first
1. Toda escritura va primero a **SQLite** y se registra en `cola_sincronizacion`
   (`tabla`, `registro_uuid`, `operacion`, `contenido_json`, `intentos`, `estado`).
2. Con internet, `SyncService` **descarga** los cambios de la nube (incremental por `updated_at`)
   y luego **sube** la cola en lotes (`upsert`).
3. **UUID** estable por registro, así no hay duplicados. **Conflictos:** gana el `updated_at` más
   reciente. Las **eliminaciones** viajan como `deleted_at` para que los demás celulares también
   borren.
4. Se sincroniza 2 s después de cada cambio, al volver a la app y cada 3 minutos. Sin conexión se
   muestra el estado y los cambios quedan guardados. Nunca se informa éxito si falló.

## 5. Base de datos

### SQLite (versión 2, migración con `onUpgrade` desde la v1)
| Tabla | Campos principales |
|---|---|
| usuarios | id, nombre, correo (UNIQUE), **remote_id** (UUID de Supabase), foto, consentimiento, creado |
| registros_estres | id, uuid, usuario_id (FK CASCADE), nivel (CHECK 0-100), estado, nota, fecha |
| sesiones | id, uuid, usuario_id, tipo, duracion_seg, animo_antes/despues (1-5), comentario, nivel_antes/despues, fecha |
| pulsera | id, uuid, usuario_id (UNIQUE), conectada, bateria, intensidad, ritmo, ultima_sync, **umbral_alerta**, **alerta_vibracion** |
| preferencias | usuario_id (PK), uuid, 12 opciones (apoyo, notificaciones, permisos) |
| **diario_emocional** | id, uuid, usuario_id, emocion, intensidad (1-5), motivo, descripcion, fecha |
| **favoritos** | id, uuid, usuario_id, tipo_recurso, recurso_id, titulo, subtitulo, imagen_url, url, fecha · UNIQUE(usuario, tipo, recurso) |
| **agenda_academica** | id, uuid, usuario_id, titulo, descripcion, tipo, fecha_evento, hora, prioridad, completado |
| **notificaciones** | id, uuid, usuario_id, titulo, mensaje, tipo, leida, referencia, fecha |
| **cola_sincronizacion** | solo local: operaciones pendientes |
| sync_estado, cache_api, frases | solo local: última descarga, caché de APIs, frases sin conexión |

Todas las tablas sincronizables tienen además `updated_at` y `sync_status`.
**Contraseñas:** la columna `password` de la v1 se elimina (`DROP COLUMN`) o se vacía en SQLite
antiguo. Ya no se guarda ninguna contraseña en el celular: las gestiona Supabase Auth (bcrypt).

### PostgreSQL (Supabase)
Las mismas tablas con `id uuid`, `usuario_id → auth.users ON DELETE CASCADE`, `created_at`,
`updated_at`, `deleted_at`, restricciones CHECK/UNIQUE e índices `(usuario_id, updated_at)`.
**RLS:** cada tabla tiene políticas `select/insert/update/delete` con `auth.uid() = usuario_id`.
La tabla `perfiles` se crea automáticamente con un trigger al registrarse.

## 6. Operaciones CRUD

| Tabla | Create | Read | Update | Delete |
|---|---|---|---|---|
| usuarios / perfiles | Registro | Login, Perfil | Editar perfil, Consentimiento | Eliminar cuenta |
| registros_estres | Medición, Sincronizar pulsera, + en Historial | Inicio, Historial, Detalle, Progreso | Editar en Historial | Deslizar / papelera |
| sesiones | Evaluación inicial | Historial, Resumen, Estadísticas | Evaluación final | Historial |
| pulsera | Al crear la cuenta | Mi pulsera, Inicio | Vincular, Vibración, Alertas | Olvidar dispositivo |
| preferencias | Al crear la cuenta | Recomendaciones | Permisos, Apoyo, Notificaciones | Cascada |
| diario_emocional | Nuevo registro | Diario, Inicio, Estadísticas | Editar registro | Deslizar / papelera |
| agenda_academica | Nueva actividad, pausas, "Ahora no" en la alerta | Agenda, Inicio | Editar, completar | Deslizar / papelera |
| favoritos | ♥ en frases, videos y música | Favoritos | — | Quitar ♥ |
| notificaciones | Alertas, agenda, pausas | Centro de notificaciones | Marcar leída | Deslizar |

## 7. Endpoints

| Servicio | Endpoint | Uso |
|---|---|---|
| DummyJSON | `GET https://dummyjson.com/quotes/random` | Frase del día (filtrada; caché diaria) |
| DummyJSON | `GET https://dummyjson.com/quotes?limit=100&skip=N` | Catálogo de frases |
| YouTube | `GET /youtube/v3/search?part=snippet&type=video&q=…&pageToken=…` | Catálogo y buscador (100 unidades) |
| YouTube | `GET /youtube/v3/videos?part=contentDetails,snippet&id=…` | Duración y descripción (1 unidad) |
| Jamendo | `GET https://api.jamendo.com/v3.0/tracks/?client_id=…&fuzzytags=…` | Música por categoría |
| Supabase Auth | `signUp`, `verifyOTP`, `signInWithPassword`, `resetPasswordForEmail`, `updateUser`, `signOut` | Cuenta |
| Supabase REST | `select / upsert / update` en cada tabla | Sincronización |
| Supabase RPC | `eliminar_mi_cuenta()` | Borra la cuenta (security definer) |

**Cuota de YouTube:** caché de 12 h en SQLite, búsqueda con *debounce* de 700 ms, paginación con
"Cargar más" y uso de la última copia guardada si falla la red o se agota la cuota.
**Frases:** DummyJSON tiene frases de todo tipo (en inglés); solo se muestran las que tratan temas de
calma y constancia, y se presentan como frases de motivación, no como recomendaciones psicológicas.

## 8. Permisos Android
`INTERNET` y `VIBRATE`, más `<queries>` para abrir enlaces https (YouTube y licencias).
**No** se piden permisos de Bluetooth porque la pulsera es simulada. Las notificaciones son
**dentro de la app** (centro de notificaciones). Para avisos del sistema con la app cerrada habría
que agregar `flutter_local_notifications`, que no se incluyó para no sumar dependencias.

## 9. Dependencias
| Paquete | Por qué |
|---|---|
| sqflite, path | SQLite (requisito del laboratorio) |
| http | Consumo de APIs REST (requisito) |
| audioplayers | Reproducción de música (requisito) |
| supabase_flutter | Auth, PostgreSQL, RPC y Edge Functions |
| url_launcher | Abrir los videos en YouTube y las licencias de Jamendo |

`crypto` se eliminó: ya no se hashean contraseñas en el celular.

## 10. Lista de pruebas
Ver `docs/PRUEBAS.md` (CRUD, registro y login reales, recuperación, persistencia de sesión,
APIs, favoritos, sincronización, otro dispositivo, modo sin conexión, seguridad entre usuarios
y compilación).
