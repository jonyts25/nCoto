-- NCoto — Seed demo MVP v1 (2 cotos, propiedades, visitas)
-- Ejecutar en entorno de PRUEBA. Ver DEMO_CREDENTIALS.md para Auth + orden.

-- ===========================================================================
-- A) Cotos + códigos de registro
-- ===========================================================================
INSERT INTO public.cotos (id, name, slug, registration_code)
VALUES
  (
    'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee'::uuid,
    'Fraccionamiento Demo Alpha',
    'demo-alpha',
    'DEMO-NCOTO-ALPHA'
  ),
  (
    'bbbbbbbb-bbbb-cccc-dddd-eeeeeeeeeeee'::uuid,
    'Fraccionamiento Demo Beta',
    'demo-beta',
    'DEMO-NCOTO-BETA'
  )
ON CONFLICT (id) DO UPDATE
SET
  name = EXCLUDED.name,
  slug = EXCLUDED.slug,
  registration_code = EXCLUDED.registration_code;

UPDATE public.cotos
SET registration_code = 'NCOTO-DEFAULT-2026'
WHERE id = '00000000-0000-4000-8000-000000000001'::uuid
  AND (registration_code IS NULL OR btrim(registration_code) = '');

-- ===========================================================================
-- B) Propiedades (8–10 por coto, 2–3 en mora)
-- ===========================================================================
INSERT INTO public.properties (coto_id, house_number, is_delinquent, display_label)
SELECT v.coto_id, v.house_number, v.is_delinquent, v.display_label
FROM (
  VALUES
    ('aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee'::uuid, '1', false, 'Casa 1'),
    ('aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee'::uuid, '2', false, 'Casa 2'),
    ('aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee'::uuid, '3', true,  'Casa 3 (mora)'),
    ('aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee'::uuid, '4', false, 'Casa 4'),
    ('aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee'::uuid, '5', true,  'Casa 5 (mora)'),
    ('aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee'::uuid, '6', false, 'Casa 6'),
    ('aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee'::uuid, '7', false, 'Casa 7'),
    ('aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee'::uuid, '8', false, 'Casa 8'),
    ('aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee'::uuid, '9', true,  'Casa 9 (mora)'),
    ('aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee'::uuid, '10', false, 'Casa 10'),
    ('bbbbbbbb-bbbb-cccc-dddd-eeeeeeeeeeee'::uuid, '1', false, 'Lote 1'),
    ('bbbbbbbb-bbbb-cccc-dddd-eeeeeeeeeeee'::uuid, '2', false, 'Lote 2'),
    ('bbbbbbbb-bbbb-cccc-dddd-eeeeeeeeeeee'::uuid, '3', true,  'Lote 3 (mora)'),
    ('bbbbbbbb-bbbb-cccc-dddd-eeeeeeeeeeee'::uuid, '4', false, 'Lote 4'),
    ('bbbbbbbb-bbbb-cccc-dddd-eeeeeeeeeeee'::uuid, '5', false, 'Lote 5'),
    ('bbbbbbbb-bbbb-cccc-dddd-eeeeeeeeeeee'::uuid, '6', true,  'Lote 6 (mora)'),
    ('bbbbbbbb-bbbb-cccc-dddd-eeeeeeeeeeee'::uuid, '7', false, 'Lote 7'),
    ('bbbbbbbb-bbbb-cccc-dddd-eeeeeeeeeeee'::uuid, '8', false, 'Lote 8'),
    ('bbbbbbbb-bbbb-cccc-dddd-eeeeeeeeeeee'::uuid, '9', false, 'Lote 9'),
    ('bbbbbbbb-bbbb-cccc-dddd-eeeeeeeeeeee'::uuid, '10', true, 'Lote 10 (mora)')
) AS v(coto_id, house_number, is_delinquent, display_label)
WHERE NOT EXISTS (
  SELECT 1 FROM public.properties p
  WHERE p.coto_id = v.coto_id
    AND lower(btrim(p.house_number)) = lower(btrim(v.house_number))
);

-- ===========================================================================
-- C) Visitas demo — ejecutar DESPUÉS de crear usuarios Auth y UPDATE profiles
--     (ver DEMO_CREDENTIALS.md). Usa emails para resolver resident_id.
-- ===========================================================================

-- Helper: fecha local México hoy (ajustar si corres en otro TZ del editor SQL)
-- Reemplaza CURRENT_DATE si necesitas un día fijo para ensayo.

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
  p.id,
  p.coto_id,
  v.guest_name,
  v.visit_type,
  v.status,
  v.valid_until,
  v.valid_day,
  v.start_time,
  v.end_time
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

-- Alpha — residente casa 4 (tenant)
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
  p.id,
  p.coto_id,
  v.guest_name,
  v.visit_type,
  v.status,
  v.valid_until,
  v.valid_day,
  v.start_time,
  v.end_time
FROM public.profiles p
CROSS JOIN (
  VALUES
    ('Visitante Beta hoy', 'eventual', 'active', (CURRENT_DATE + 1)::timestamptz, CURRENT_DATE::date, '09:00:00'::time, '17:00:00'::time),
    ('DHL paquetería', 'paqueteria', 'active', (CURRENT_DATE + 1)::timestamptz, CURRENT_DATE::date, '08:00:00'::time, '20:00:00'::time),
    ('Servicio gas', 'servicio', 'active', (CURRENT_DATE + 1)::timestamptz, CURRENT_DATE::date, '10:00:00'::time, '13:00:00'::time)
) AS v(guest_name, visit_type, status, valid_until, valid_day, start_time, end_time)
WHERE p.email = 'beta.residente1@ncoto.demo'
  AND p.coto_id = 'bbbbbbbb-bbbb-cccc-dddd-eeeeeeeeeeee'::uuid;

-- Frecuente: schedule JSON (jueves 09-10)
UPDATE public.visits
SET schedule = '[{"weekday": 4, "start": "09:00", "end": "10:00"}]'::jsonb
WHERE guest_name = 'Visita frecuente jardinería'
  AND visit_type = 'frecuente';

-- ===========================================================================
-- D) Verificación rápida
-- ===========================================================================
-- SELECT c.name, c.registration_code, count(p.id) AS properties
-- FROM public.cotos c
-- LEFT JOIN public.properties p ON p.coto_id = c.id
-- WHERE c.id IN ('aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee', 'bbbbbbbb-bbbb-cccc-dddd-eeeeeeeeeeee')
-- GROUP BY c.id, c.name, c.registration_code;
