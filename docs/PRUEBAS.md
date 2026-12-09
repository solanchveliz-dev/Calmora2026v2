# Calmora 2.0 · Guía de pruebas paso a paso (CMD de Windows)

Marca cada casilla cuando la pruebes y toma una captura (guárdalas en `docs/capturas`).

## 0. Preparar (una sola vez)
```bat
cd C:\proyectos\calmora
copy .env.example .env
notepad .env
```
Completa en el archivo `.env`: SUPABASE_URL, SUPABASE_ANON_KEY, YOUTUBE_API_KEY y JAMENDO_CLIENT_ID.
En Supabase ejecuta `supabase/schema.sql` en el **SQL Editor** y agrega `{{ .Token }}` en las
plantillas *Confirm signup* y *Reset Password* (ver README, sección 2.1).

```bat
flutter clean
flutter pub get
flutter analyze
flutter test
flutter devices
flutter run --dart-define-from-file=.env
```

Capturas desde CMD (en otra ventana, con la app abierta):
```bat
mkdir docs\capturas
flutter screenshot -o docs\capturas\01_splash.png
```

## 1. Cuenta (Supabase Auth)
- [ ] **Registro real:** Regístrate → llega un correo con un código → escríbelo en *Verifica tu correo*.
- [ ] En Supabase → *Authentication → Users* aparece el usuario; en *Table Editor → perfiles*, su nombre.
- [ ] **Consentimiento → Permisos → Vincular pulsera** (flujo inicial).
- [ ] **Persistencia de sesión:** cierra la app por completo y ábrela → entra directo al Inicio.
- [ ] **Cerrar sesión** (Perfil) → vuelve al Login.
- [ ] **Login:** con contraseña incorrecta muestra un error claro; con la correcta entra.
- [ ] **Recuperar contraseña:** *¿Olvidaste tu contraseña?* → código del correo → nueva contraseña → entra.

## 2. CRUD SQLite
- [ ] **Medición:** Inicio → *Medir mi estrés* (dato simulado) → aparece en Progreso › Historial.
- [ ] **Historial:** `+` (CREATE), tocar una medición → Detalle (READ) → *Editar* (UPDATE) → *Eliminar* (DELETE).
- [ ] **Diario:** Bienestar → Diario → *Nuevo* → editar → deslizar para eliminar.
- [ ] **Agenda:** Bienestar → Agenda → agregar un examen para mañana → marcarlo completado → editar → eliminar.
- [ ] **Recordatorios:** Bienestar → Recordatorios → *Pomodoro* (crea pausas en la agenda).
- [ ] **Sesión guiada:** Herramientas → Respiración → evaluación inicial → ejercicio → evaluación final → **Resumen** con la diferencia real.
- [ ] **Perfil:** Editar perfil (nombre) · Preferencias · Alertas de la pulsera (umbral).

## 3. APIs
- [ ] **DummyJSON:** Inicio → *Frase del día* (botón ↻ = actualizar) · Bienestar → Frases → *Cargar más* · ♥ favorito.
- [ ] **YouTube:** Herramientas → Biblioteca de videos → categorías, buscador, *Cargar más*, detalle → *Reproducir en YouTube* · ♥.
- [ ] **Jamendo:** Herramientas → Biblioteca musical → reproducir, pausar, siguiente, anterior, barra de progreso, portada, artista · ♥.
- [ ] **Favoritos:** Bienestar → Mis favoritos (filtros Frases / Videos / Música).

## 4. Sincronización
- [ ] Perfil → *Sincronización con la nube* → *Sincronizar ahora* → "Todo sincronizado".
- [ ] En Supabase → *Table Editor* aparecen las filas (registros_estres, diario_emocional, agenda_academica…).
- [ ] **Sin conexión:** activa el modo avión → crea una medición y un registro del diario → el indicador dice
      *"Sin conexión · N cambios guardados"* → desactiva el modo avión → vuelve a la app → se sincroniza solo.
- [ ] **Eliminación:** borra un registro en la app → en Supabase la fila queda con `deleted_at`.
- [ ] **Otro dispositivo:** inicia sesión con la misma cuenta en otro emulador o celular → aparecen el
      historial, el diario, la agenda, los favoritos y las preferencias.
- [ ] **Sin duplicados:** sincroniza dos veces seguidas → la cantidad de filas en Supabase no cambia.

Emulador extra desde CMD (si tienes otro AVD creado):
```bat
flutter emulators
flutter emulators --launch NOMBRE_DEL_EMULADOR
flutter run -d emulator-5556 --dart-define-from-file=.env
```

## 5. Seguridad entre usuarios (RLS)
- [ ] Crea una segunda cuenta (usuario B) → no ve ningún dato del usuario A.
- [ ] En Supabase → SQL Editor:
```sql
-- Debe devolver una política por operación en cada tabla
select tablename, policyname, cmd from pg_policies where schemaname = 'public' order by 1, 3;
-- RLS activado en todas las tablas
select relname, relrowsecurity from pg_class
where relname in ('perfiles','registros_estres','sesiones','pulsera','preferencias',
                  'diario_emocional','favoritos','agenda_academica','notificaciones');
```
- [ ] **Eliminar cuenta:** Perfil → Privacidad y seguridad → Eliminar mis datos → el usuario desaparece de
      *Authentication → Users* y sus filas se borran en cascada.

## 6. Compilación Android
```bat
flutter build apk --release --dart-define-from-file=.env
explorer build\app\outputs\flutter-apk
```
- [ ] Instala `app-release.apk` en un celular y repite el login.

## Problemas frecuentes
| Mensaje | Solución |
|---|---|
| "La nube no está configurada" | Falta `--dart-define-from-file=.env` o el archivo `.env` está vacío. |
| "Falta crear las tablas en Supabase" | Ejecuta `supabase/schema.sql`. |
| El correo trae un enlace y no un código | Agrega `{{ .Token }}` en la plantilla del correo. |
| "Demasiados intentos" | Límite de correos de Supabase: espera unos minutos o usa SMTP propio. |
| YouTube: "API key no es válida" / "Activa YouTube Data API v3" | Revisa la clave y habilita la API. |
| YouTube: "restringida a Android" | Agrega `YOUTUBE_ANDROID_CERT` (SHA-1: `cd android && gradlew signingReport`). |
| Música: "Configura JAMENDO_CLIENT_ID" | Agrega el Client ID; mientras tanto se usan las pistas incluidas. |
