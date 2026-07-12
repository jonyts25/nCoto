-- NCoto — Verificación de producción / remoto (ejecutar en Supabase SQL Editor)
-- Copiar resultados al checklist del PR MVP close v1.

-- ---------------------------------------------------------------------------
-- 1) Migraciones aplicadas (debe incluir Fase 1.1 y mvp_close_v1)
-- ---------------------------------------------------------------------------
SELECT version, name
FROM supabase_migrations.schema_migrations
ORDER BY version;

-- Esperado: 15 filas mínimo (14 previas + 20260712120000_mvp_close_v1)
-- Crítico: debe existir 20260616180000_visit_usage_mode_access_cycles

SELECT EXISTS (
  SELECT 1 FROM supabase_migrations.schema_migrations
  WHERE version = '20260616180000'
) AS fase_1_1_applied;

SELECT EXISTS (
  SELECT 1 FROM supabase_migrations.schema_migrations
  WHERE version = '20260712120000'
) AS mvp_close_v1_applied;

-- ---------------------------------------------------------------------------
-- 2) RPCs Fase 1.1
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
    'report_emergency'
  )
ORDER BY proname;

-- ---------------------------------------------------------------------------
-- 3) Coto seed por defecto + códigos de registro
-- ---------------------------------------------------------------------------
SELECT id, name, slug, registration_code
FROM public.cotos
WHERE id = '00000000-0000-4000-8000-000000000001'::uuid
   OR registration_code IS NOT NULL
ORDER BY name;

-- ---------------------------------------------------------------------------
-- 4) Realtime publication
-- ---------------------------------------------------------------------------
SELECT schemaname, tablename
FROM pg_publication_tables
WHERE pubname = 'supabase_realtime'
  AND tablename IN ('properties', 'emergency_alerts')
ORDER BY tablename;

-- ---------------------------------------------------------------------------
-- 5) Bucket payment-proofs (Storage)
-- ---------------------------------------------------------------------------
SELECT id, name, public
FROM storage.buckets
WHERE id = 'payment-proofs';

-- ---------------------------------------------------------------------------
-- 6) Edge Functions — verificar en Dashboard → Edge Functions:
--    admin-create-user (desplegada)
--    push-notifications (NO requerida MVP v1)
