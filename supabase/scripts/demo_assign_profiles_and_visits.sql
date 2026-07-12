-- NCoto — Asignar perfiles demo + visitas (sección C)
-- UUID Auth verificados 2026-07-12. Contraseña: DemoNCoto2026!
-- Ejecutar en SQL Editor del proyecto NCoto (qldbilzfnfpesxydlyuc).

-- ===========================================================================
-- 1) UPDATE profiles
--     (desactiva trigger de rol: el SQL Editor no tiene auth.uid() admin)
-- ===========================================================================

ALTER TABLE public.profiles DISABLE TRIGGER trg_profiles_role_change;

-- ALPHA residente 1 (casa 10, owner)
UPDATE public.profiles SET
  coto_id = 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee'::uuid,
  role = 'resident',
  property_id = 'cccccccc-cccc-4ccc-8ccc-cccccccccc10'::uuid,
  house_number = '10',
  display_name = 'Vecino Alpha 10',
  full_name = 'Vecino Alpha 10',
  approval_status = 'approved',
  occupancy_kind = 'owner',
  email = 'alpha.residente1@ncoto.demo'
WHERE id = 'fe20bf9d-f29e-402d-a54a-fdf3b7cc2bd3'::uuid;

-- ALPHA residente 2 (casa 4, tenant)
UPDATE public.profiles SET
  coto_id = 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee'::uuid,
  role = 'resident',
  property_id = '2e9a3014-c32b-4674-8c1e-ae53dda37be4'::uuid,
  house_number = '4',
  display_name = 'Inquilino Alpha 4',
  full_name = 'Inquilino Alpha 4',
  approval_status = 'approved',
  occupancy_kind = 'tenant',
  email = 'alpha.residente2@ncoto.demo'
WHERE id = '928e9fce-a74e-4030-aea7-4dd6d3cf76e0'::uuid;

-- ALPHA residente 3 (pending onboarding)
UPDATE public.profiles SET
  coto_id = 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee'::uuid,
  role = 'resident',
  property_id = NULL,
  house_number = NULL,
  display_name = 'Residente Alpha Pending',
  full_name = 'Residente Alpha Pending',
  approval_status = 'pending',
  occupancy_kind = NULL,
  email = 'alpha.residente3@ncoto.demo'
WHERE id = '8ad9845f-1c53-4501-a878-9c6cbee84d36'::uuid;

-- ALPHA guardia
UPDATE public.profiles SET
  coto_id = 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee'::uuid,
  role = 'guard',
  property_id = NULL,
  house_number = NULL,
  display_name = 'Guardia Alpha',
  full_name = 'Guardia Alpha',
  approval_status = 'approved',
  occupancy_kind = NULL,
  email = 'alpha.guardia@ncoto.demo'
WHERE id = 'b0bbf5ba-7469-4af2-847c-bd5c7c0b9516'::uuid;

-- ALPHA admin
UPDATE public.profiles SET
  coto_id = 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee'::uuid,
  role = 'coto_admin',
  property_id = NULL,
  house_number = NULL,
  display_name = 'Admin Alpha',
  full_name = 'Admin Alpha',
  approval_status = 'approved',
  occupancy_kind = NULL,
  email = 'alpha.admin@ncoto.demo'
WHERE id = '5bb5ef24-50c0-421e-876f-b7e3f098532c'::uuid;

-- BETA residente 1 (casa/lote 2)
UPDATE public.profiles SET
  coto_id = 'bbbbbbbb-bbbb-cccc-dddd-eeeeeeeeeeee'::uuid,
  role = 'resident',
  property_id = '2e790258-d0a4-4af9-9c9d-252cc5c01575'::uuid,
  house_number = '2',
  display_name = 'Vecino Beta 2',
  full_name = 'Vecino Beta 2',
  approval_status = 'approved',
  occupancy_kind = 'owner',
  email = 'beta.residente1@ncoto.demo'
WHERE id = '132518a8-db55-4498-9a45-bf646b95b114'::uuid;

-- BETA guardia
UPDATE public.profiles SET
  coto_id = 'bbbbbbbb-bbbb-cccc-dddd-eeeeeeeeeeee'::uuid,
  role = 'guard',
  property_id = NULL,
  house_number = NULL,
  display_name = 'Guardia Beta',
  full_name = 'Guardia Beta',
  approval_status = 'approved',
  occupancy_kind = NULL,
  email = 'beta.guardia@ncoto.demo'
WHERE id = '3b562e72-ec59-4141-960b-1fdf7e3c3ce8'::uuid;

-- BETA admin
UPDATE public.profiles SET
  coto_id = 'bbbbbbbb-bbbb-cccc-dddd-eeeeeeeeeeee'::uuid,
  role = 'coto_admin',
  property_id = NULL,
  house_number = NULL,
  display_name = 'Admin Beta',
  full_name = 'Admin Beta',
  approval_status = 'approved',
  occupancy_kind = NULL,
  email = 'beta.admin@ncoto.demo'
WHERE id = '935e09b0-7408-4468-9080-a9ec1915425e'::uuid;

ALTER TABLE public.profiles ENABLE TRIGGER trg_profiles_role_change;

-- ===========================================================================
-- 2) Sección C — visitas demo
-- ===========================================================================

DELETE FROM public.visits v
USING public.profiles p
WHERE v.resident_id = p.id
  AND p.email LIKE '%@ncoto.demo'
  AND p.coto_id IN (
    'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee'::uuid,
    'bbbbbbbb-bbbb-cccc-dddd-eeeeeeeeeeee'::uuid
  );

-- Alpha — residente casa 10
INSERT INTO public.visits (
  resident_id, coto_id, guest_name, visit_type, status, valid_until, valid_day, start_time, end_time
)
SELECT
  p.id, p.coto_id, v.guest_name, v.visit_type, v.status,
  v.valid_until, v.valid_day, v.start_time, v.end_time
FROM public.profiles p
CROSS JOIN (
  VALUES
    ('Juan Pérez (eventual hoy)', 'eventual', 'active', (CURRENT_DATE + 1)::timestamptz, CURRENT_DATE::date, '09:00:00'::time, '18:00:00'::time),
    ('María López (eventual usada)', 'eventual', 'used', (CURRENT_DATE + 1)::timestamptz, CURRENT_DATE::date, '08:00:00'::time, '12:00:00'::time),
    ('Técnico Telmex', 'servicio', 'active', (CURRENT_DATE + 1)::timestamptz, CURRENT_DATE::date, '10:00:00'::time, '14:00:00'::time),
    ('Amazon paquete', 'paqueteria', 'active', (CURRENT_DATE + 1)::timestamptz, CURRENT_DATE::date, '08:00:00'::time, '20:00:00'::time),
    ('Proveedor CFE', 'servicio', 'used', (CURRENT_DATE + 1)::timestamptz, (CURRENT_DATE - 1)::date, '09:00:00'::time, '11:00:00'::time),
    ('Visita frecuente jardinería', 'frecuente', 'active', (CURRENT_DATE + 365)::timestamptz, NULL::date, NULL::time, NULL::time)
) AS v(guest_name, visit_type, status, valid_until, valid_day, start_time, end_time)
WHERE p.email = 'alpha.residente1@ncoto.demo'
  AND p.coto_id = 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee'::uuid;

-- Alpha — residente casa 4
INSERT INTO public.visits (
  resident_id, coto_id, guest_name, visit_type, status, valid_until, valid_day, start_time, end_time
)
SELECT
  p.id, p.coto_id, 'Invitado casa 4', 'eventual', 'active',
  (CURRENT_DATE + 1)::timestamptz, CURRENT_DATE::date, '11:00:00'::time, '19:00:00'::time
FROM public.profiles p
WHERE p.email = 'alpha.residente2@ncoto.demo';

-- Beta — residente
INSERT INTO public.visits (
  resident_id, coto_id, guest_name, visit_type, status, valid_until, valid_day, start_time, end_time
)
SELECT
  p.id, p.coto_id, v.guest_name, v.visit_type, v.status,
  v.valid_until, v.valid_day, v.start_time, v.end_time
FROM public.profiles p
CROSS JOIN (
  VALUES
    ('Visitante Beta hoy', 'eventual', 'active', (CURRENT_DATE + 1)::timestamptz, CURRENT_DATE::date, '09:00:00'::time, '17:00:00'::time),
    ('DHL paquetería', 'paqueteria', 'active', (CURRENT_DATE + 1)::timestamptz, CURRENT_DATE::date, '08:00:00'::time, '20:00:00'::time),
    ('Servicio gas', 'servicio', 'active', (CURRENT_DATE + 1)::timestamptz, CURRENT_DATE::date, '10:00:00'::time, '13:00:00'::time)
) AS v(guest_name, visit_type, status, valid_until, valid_day, start_time, end_time)
WHERE p.email = 'beta.residente1@ncoto.demo'
  AND p.coto_id = 'bbbbbbbb-bbbb-cccc-dddd-eeeeeeeeeeee'::uuid;

UPDATE public.visits
SET schedule = '[{"weekday": 4, "start": "09:00", "end": "10:00"}]'::jsonb
WHERE guest_name = 'Visita frecuente jardinería'
  AND visit_type = 'frecuente';

-- ===========================================================================
-- 3) Verificación
-- ===========================================================================
SELECT email, role::text, coto_id::text, house_number, approval_status::text
FROM public.profiles
WHERE email LIKE '%@ncoto.demo'
  AND email NOT LIKE 'demo.%'
ORDER BY email;

SELECT p.email, count(v.id)::int AS visits
FROM public.profiles p
LEFT JOIN public.visits v ON v.resident_id = p.id
WHERE p.email IN (
  'alpha.residente1@ncoto.demo',
  'alpha.residente2@ncoto.demo',
  'beta.residente1@ncoto.demo'
)
GROUP BY p.email
ORDER BY p.email;
