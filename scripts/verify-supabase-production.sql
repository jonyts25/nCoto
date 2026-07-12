-- NCoto — Verificación de producción / remoto (Supabase SQL Editor)
-- Ejecutar BLOQUE POR BLOQUE si el editor falla en un solo batch.
--
-- Si ves: column "registration_code" does not exist
--   → La migración 20260712120000_mvp_close_v1.sql NO está aplicada.
--   → Aplica primero: supabase db push  (o pega supabase/migrations/20260712120000_mvp_close_v1.sql)

-- ---------------------------------------------------------------------------
-- 0) Resumen rápido (siempre seguro — no usa registration_code)
-- ---------------------------------------------------------------------------
SELECT EXISTS (
  SELECT 1 FROM supabase_migrations.schema_migrations
  WHERE version = '20260616180000'
) AS fase_1_1_applied;

SELECT EXISTS (
  SELECT 1 FROM supabase_migrations.schema_migrations
  WHERE version = '20260712120000'
) AS mvp_close_v1_applied;

SELECT EXISTS (
  SELECT 1 FROM information_schema.columns
  WHERE table_schema = 'public'
    AND table_name = 'cotos'
    AND column_name = 'registration_code'
) AS registration_code_column_exists;

SELECT EXISTS (
  SELECT 1 FROM information_schema.tables
  WHERE table_schema = 'public'
    AND table_name = 'emergency_alerts'
) AS emergency_alerts_table_exists;

-- ---------------------------------------------------------------------------
-- 1) Migraciones aplicadas
-- ---------------------------------------------------------------------------
SELECT version, name
FROM supabase_migrations.schema_migrations
ORDER BY version;

-- Esperado tras MVP close: 15 filas (incl. 20260616180000 y 20260712120000)

-- ---------------------------------------------------------------------------
-- 2) RPCs críticas
-- ---------------------------------------------------------------------------
SELECT proname
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND proname IN (
    'peek_visit_access_action',
    'register_visit_access',
    'get_guard_visit_for_security',
    'list_guard_todays_visits',
    'list_guard_visit_log',
    'report_emergency',
    'lookup_coto_by_registration_code'
  )
ORDER BY proname;

-- Sin mvp_close_v1: faltan get_guard_*, report_emergency, lookup_coto_*

-- ---------------------------------------------------------------------------
-- 3) Coto por defecto (sin registration_code — funciona antes y después)
-- ---------------------------------------------------------------------------
SELECT id, name, slug
FROM public.cotos
WHERE id = '00000000-0000-4000-8000-000000000001'::uuid;

-- 3b) Códigos de registro — SOLO si mvp_close_v1_applied = true
-- (Si registration_code_column_exists = false, NO ejecutes este SELECT)
/*
SELECT id, name, slug, registration_code
FROM public.cotos
WHERE id = '00000000-0000-4000-8000-000000000001'::uuid
   OR registration_code IS NOT NULL
ORDER BY name;
*/

-- ---------------------------------------------------------------------------
-- 4) Realtime publication
-- ---------------------------------------------------------------------------
SELECT schemaname, tablename
FROM pg_publication_tables
WHERE pubname = 'supabase_realtime'
  AND tablename IN ('properties', 'emergency_alerts')
ORDER BY tablename;

-- properties: requerido MVP mora
-- emergency_alerts: requiere mvp_close_v1

-- ---------------------------------------------------------------------------
-- 5) Bucket payment-proofs (Storage) — no bloqueante v1
-- ---------------------------------------------------------------------------
SELECT id, name, public
FROM storage.buckets
WHERE id = 'payment-proofs';

-- ---------------------------------------------------------------------------
-- 6) Edge Functions — Dashboard → Edge Functions (manual)
--    admin-create-user: desplegada
--    push-notifications: NO requerida MVP v1
