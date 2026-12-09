-- =====================================================================
--  Calmora · Esquema remoto (Supabase / PostgreSQL)
--  Ejecutar completo en: Supabase → SQL Editor → New query → Run
--  Se puede volver a ejecutar sin errores (usa IF NOT EXISTS / OR REPLACE).
--
--  Cada usuario solo puede ver y modificar SUS filas (Row Level Security).
--  Los ids son UUID generados en el celular: así el mismo registro tiene
--  el mismo id en SQLite y en PostgreSQL y no se duplica al sincronizar.
--  Las eliminaciones se marcan con deleted_at para que los otros
--  celulares también las borren.
-- =====================================================================

create extension if not exists pgcrypto;

-- ---------------------------------------------------------------------
-- Función común: updated_at no puede quedar vacío
-- ---------------------------------------------------------------------
create or replace function public.tocar_updated_at()
returns trigger language plpgsql as $$
begin
  if new.updated_at is null then
    new.updated_at := now();
  end if;
  return new;
end $$;

-- =====================================================================
-- PERFILES (1 a 1 con auth.users)
-- =====================================================================
create table if not exists public.perfiles (
  id             uuid primary key references auth.users(id) on delete cascade,
  nombre         text not null default '',
  correo         text,
  foto           text,
  consentimiento boolean not null default false,
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now()
);

-- Crea el perfil automáticamente al registrarse (nombre desde los metadatos).
create or replace function public.crear_perfil_nuevo_usuario()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.perfiles (id, nombre, correo)
  values (new.id, coalesce(new.raw_user_meta_data ->> 'nombre', ''), new.email)
  on conflict (id) do nothing;
  return new;
end $$;

drop trigger if exists al_crear_usuario on auth.users;
create trigger al_crear_usuario
  after insert on auth.users
  for each row execute function public.crear_perfil_nuevo_usuario();

-- =====================================================================
-- REGISTROS DE ESTRÉS (simulados por la pulsera)
-- =====================================================================
create table if not exists public.registros_estres (
  id          uuid primary key default gen_random_uuid(),
  usuario_id  uuid not null default auth.uid() references auth.users(id) on delete cascade,
  nivel       int  not null check (nivel between 0 and 100),
  estado      text not null check (estado in ('Tranquilo', 'Moderado', 'Alto')),
  nota        text,
  fecha       timestamp not null,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  deleted_at  timestamptz
);

-- =====================================================================
-- SESIONES DE BIENESTAR
-- =====================================================================
create table if not exists public.sesiones (
  id            uuid primary key default gen_random_uuid(),
  usuario_id    uuid not null default auth.uid() references auth.users(id) on delete cascade,
  tipo          text not null check (tipo in ('Respiración', 'Música', 'Vibración', 'Video')),
  duracion_seg  int  not null default 0 check (duracion_seg >= 0),
  animo_antes   int  check (animo_antes between 1 and 5),
  animo_despues int  check (animo_despues between 1 and 5),
  comentario    text,
  nivel_antes   text,
  nivel_despues text,
  fecha         timestamp not null,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),
  deleted_at    timestamptz
);

-- =====================================================================
-- PULSERA (simulada) · una por usuario
-- =====================================================================
create table if not exists public.pulsera (
  id               uuid primary key default gen_random_uuid(),
  usuario_id       uuid not null unique default auth.uid() references auth.users(id) on delete cascade,
  nombre           text not null default 'Calmora Band',
  conectada        boolean not null default false,
  bateria          int  not null default 0 check (bateria between 0 and 100),
  intensidad       int  not null default 70 check (intensidad between 0 and 100),
  ritmo            text not null default 'Suave',
  ultima_sync      timestamp,
  umbral_alerta    int  not null default 65 check (umbral_alerta between 35 and 95),
  alerta_vibracion boolean not null default true,
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now(),
  deleted_at       timestamptz
);

-- =====================================================================
-- PREFERENCIAS · una por usuario
-- =====================================================================
create table if not exists public.preferencias (
  id                  uuid primary key default gen_random_uuid(),
  usuario_id          uuid not null unique default auth.uid() references auth.users(id) on delete cascade,
  musica              boolean not null default true,
  respiracion         boolean not null default true,
  videos              boolean not null default true,
  vibracion           boolean not null default true,
  notif_general       boolean not null default true,
  notif_alertas       boolean not null default true,
  notif_recordatorios boolean not null default true,
  notif_consejos      boolean not null default true,
  notif_novedades     boolean not null default false,
  perm_bluetooth      boolean not null default true,
  perm_notificaciones boolean not null default true,
  perm_actividad      boolean not null default true,
  created_at          timestamptz not null default now(),
  updated_at          timestamptz not null default now(),
  deleted_at          timestamptz
);

-- =====================================================================
-- DIARIO EMOCIONAL
-- =====================================================================
create table if not exists public.diario_emocional (
  id          uuid primary key default gen_random_uuid(),
  usuario_id  uuid not null default auth.uid() references auth.users(id) on delete cascade,
  emocion     text not null check (emocion in ('Feliz', 'Tranquilo', 'Motivado', 'Cansado',
                                               'Ansioso', 'Estresado', 'Triste', 'Enojado')),
  intensidad  int  not null check (intensidad between 1 and 5),
  motivo      text,
  descripcion text,
  fecha       timestamp not null,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  deleted_at  timestamptz
);

-- =====================================================================
-- FAVORITOS (frases, videos y música)
-- =====================================================================
create table if not exists public.favoritos (
  id           uuid primary key default gen_random_uuid(),
  usuario_id   uuid not null default auth.uid() references auth.users(id) on delete cascade,
  tipo_recurso text not null check (tipo_recurso in ('frase', 'video', 'musica')),
  recurso_id   text not null,
  titulo       text not null,
  subtitulo    text,
  imagen_url   text,
  url          text,
  fecha        timestamp not null,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now(),
  deleted_at   timestamptz,
  constraint favoritos_unico unique (usuario_id, tipo_recurso, recurso_id)
);

-- =====================================================================
-- AGENDA ACADÉMICA
-- =====================================================================
create table if not exists public.agenda_academica (
  id           uuid primary key default gen_random_uuid(),
  usuario_id   uuid not null default auth.uid() references auth.users(id) on delete cascade,
  titulo       text not null check (length(trim(titulo)) > 0),
  descripcion  text,
  tipo         text not null check (tipo in ('Examen', 'Tarea', 'Exposición',
                 'Entrega de proyecto', 'Horario de estudio', 'Pausa de descanso')),
  fecha_evento date not null,
  hora         text check (hora is null or hora = '' or hora ~ '^[0-2][0-9]:[0-5][0-9]$'),
  prioridad    text not null default 'Media' check (prioridad in ('Alta', 'Media', 'Baja')),
  completado   boolean not null default false,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now(),
  deleted_at   timestamptz
);

-- =====================================================================
-- NOTIFICACIONES (centro de notificaciones dentro de la app)
-- =====================================================================
create table if not exists public.notificaciones (
  id          uuid primary key default gen_random_uuid(),
  usuario_id  uuid not null default auth.uid() references auth.users(id) on delete cascade,
  titulo      text not null,
  mensaje     text,
  tipo        text not null default 'sistema'
                check (tipo in ('alerta', 'recordatorio', 'agenda', 'consejo', 'sistema')),
  leida       boolean not null default false,
  referencia  text,
  fecha       timestamp not null,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  deleted_at  timestamptz
);

-- =====================================================================
-- ÍNDICES (consultas por usuario y descarga incremental por updated_at)
-- =====================================================================
create index if not exists idx_registros_usuario_upd on public.registros_estres (usuario_id, updated_at);
create index if not exists idx_registros_usuario_fecha on public.registros_estres (usuario_id, fecha);
create index if not exists idx_sesiones_usuario_upd on public.sesiones (usuario_id, updated_at);
create index if not exists idx_pulsera_usuario_upd on public.pulsera (usuario_id, updated_at);
create index if not exists idx_preferencias_usuario_upd on public.preferencias (usuario_id, updated_at);
create index if not exists idx_diario_usuario_upd on public.diario_emocional (usuario_id, updated_at);
create index if not exists idx_favoritos_usuario_upd on public.favoritos (usuario_id, updated_at);
create index if not exists idx_agenda_usuario_upd on public.agenda_academica (usuario_id, updated_at);
create index if not exists idx_agenda_usuario_fecha on public.agenda_academica (usuario_id, fecha_evento);
create index if not exists idx_notif_usuario_upd on public.notificaciones (usuario_id, updated_at);

-- =====================================================================
-- TRIGGERS updated_at + ROW LEVEL SECURITY
-- =====================================================================
do $$
declare
  t text;
begin
  foreach t in array array['perfiles', 'registros_estres', 'sesiones', 'pulsera',
                           'preferencias', 'diario_emocional', 'favoritos',
                           'agenda_academica', 'notificaciones']
  loop
    execute format('drop trigger if exists tocar_%1$s on public.%1$s', t);
    execute format('create trigger tocar_%1$s before insert or update on public.%1$s
                    for each row execute function public.tocar_updated_at()', t);

    execute format('alter table public.%I enable row level security', t);
    execute format('drop policy if exists "%1$s_select" on public.%1$s', t);
    execute format('drop policy if exists "%1$s_insert" on public.%1$s', t);
    execute format('drop policy if exists "%1$s_update" on public.%1$s', t);
    execute format('drop policy if exists "%1$s_delete" on public.%1$s', t);
  end loop;

  -- Tablas con columna usuario_id
  foreach t in array array['registros_estres', 'sesiones', 'pulsera', 'preferencias',
                           'diario_emocional', 'favoritos', 'agenda_academica',
                           'notificaciones']
  loop
    execute format('create policy "%1$s_select" on public.%1$s for select
                    to authenticated using ((select auth.uid()) = usuario_id)', t);
    execute format('create policy "%1$s_insert" on public.%1$s for insert
                    to authenticated with check ((select auth.uid()) = usuario_id)', t);
    execute format('create policy "%1$s_update" on public.%1$s for update
                    to authenticated using ((select auth.uid()) = usuario_id)
                    with check ((select auth.uid()) = usuario_id)', t);
    execute format('create policy "%1$s_delete" on public.%1$s for delete
                    to authenticated using ((select auth.uid()) = usuario_id)', t);
  end loop;
end $$;

-- Perfiles: la clave es el propio id del usuario
create policy "perfiles_select" on public.perfiles for select
  to authenticated using ((select auth.uid()) = id);
create policy "perfiles_insert" on public.perfiles for insert
  to authenticated with check ((select auth.uid()) = id);
create policy "perfiles_update" on public.perfiles for update
  to authenticated using ((select auth.uid()) = id) with check ((select auth.uid()) = id);
create policy "perfiles_delete" on public.perfiles for delete
  to authenticated using ((select auth.uid()) = id);

-- =====================================================================
-- ELIMINAR CUENTA (función de backend)
-- La app NO tiene la clave service_role. Esta función se ejecuta con
-- permisos del servidor pero solo puede borrar al usuario que la llama.
-- Al borrar auth.users, ON DELETE CASCADE elimina todos sus datos.
-- =====================================================================
create or replace function public.eliminar_mi_cuenta()
returns void language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then
    raise exception 'No autenticado';
  end if;
  delete from auth.users where id = auth.uid();
end $$;

revoke all on function public.eliminar_mi_cuenta() from public, anon;
grant execute on function public.eliminar_mi_cuenta() to authenticated;

-- =====================================================================
-- (Opcional) Limpieza: borra definitivamente lo marcado hace más de 30 días
-- select cron.schedule('limpiar-borrados', '0 4 * * *', $$
--   delete from public.registros_estres where deleted_at < now() - interval '30 days';
-- $$);
-- =====================================================================
