-- NCoto MVP v1 close — registro por código de coto, emergencias caseta (Realtime),
-- vistas RPC guardia con datos mínimos, publicación Realtime emergency_alerts.
-- Requiere 20260616180000_visit_usage_mode_access_cycles.sql aplicada (Fase 1.1).

-- ---------------------------------------------------------------------------
-- 1) Código de registro por coto
-- ---------------------------------------------------------------------------
ALTER TABLE public.cotos
  ADD COLUMN IF NOT EXISTS registration_code text;

COMMENT ON COLUMN public.cotos.registration_code IS
  'Código corto que el residente ingresa al registrarse (ej. CASA-VERDE-2026).';

CREATE UNIQUE INDEX IF NOT EXISTS cotos_registration_code_unique
  ON public.cotos (lower(btrim(registration_code)))
  WHERE registration_code IS NOT NULL AND btrim(registration_code) <> '';

UPDATE public.cotos
SET registration_code = 'NCOTO-DEFAULT-2026'
WHERE id = '00000000-0000-4000-8000-000000000001'::uuid
  AND (registration_code IS NULL OR btrim(registration_code) = '');

-- ---------------------------------------------------------------------------
-- 2) Registro: coto por código (raw_user_meta_data.registration_code)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.handle_new_user_profile()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO public
AS $$
DECLARE
  reg_code text;
  target_coto uuid;
BEGIN
  reg_code := NULLIF(btrim(NEW.raw_user_meta_data->>'registration_code'), '');

  IF reg_code IS NULL THEN
    RAISE EXCEPTION 'Ingresa el código de tu fraccionamiento para registrarte.'
      USING ERRCODE = 'P0001';
  END IF;

  SELECT c.id INTO target_coto
  FROM public.cotos c
  WHERE lower(btrim(c.registration_code)) = lower(reg_code)
  LIMIT 1;

  IF target_coto IS NULL THEN
    RAISE EXCEPTION 'Código de fraccionamiento inválido. Verifica con administración.'
      USING ERRCODE = 'P0001';
  END IF;

  INSERT INTO public.profiles (id, coto_id, email, role, approval_status)
  VALUES (
    NEW.id,
    target_coto,
    lower(btrim(NEW.email)),
    'resident'::public.user_role,
    'pending'::public.profile_approval_status
  )
  ON CONFLICT (id) DO UPDATE
  SET
    email = COALESCE(EXCLUDED.email, public.profiles.email),
    coto_id = COALESCE(public.profiles.coto_id, EXCLUDED.coto_id);

  RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION public.lookup_coto_by_registration_code(p_code text)
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO public
AS $$
DECLARE
  v_name text;
BEGIN
  IF p_code IS NULL OR btrim(p_code) = '' THEN
    RETURN jsonb_build_object('valid', false, 'message', 'Ingresa un código.');
  END IF;

  SELECT c.name INTO v_name
  FROM public.cotos c
  WHERE lower(btrim(c.registration_code)) = lower(btrim(p_code))
  LIMIT 1;

  IF v_name IS NULL THEN
    RETURN jsonb_build_object('valid', false, 'message', 'Código no reconocido.');
  END IF;

  RETURN jsonb_build_object('valid', true, 'coto_name', v_name);
END;
$$;

GRANT EXECUTE ON FUNCTION public.lookup_coto_by_registration_code(text) TO anon;
GRANT EXECUTE ON FUNCTION public.lookup_coto_by_registration_code(text) TO authenticated;

-- ---------------------------------------------------------------------------
-- 3) Emergencias — tabla + RPC + Realtime (sin push/WhatsApp)
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.emergency_alerts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  coto_id uuid NOT NULL REFERENCES public.cotos (id) ON DELETE CASCADE,
  resident_id uuid NOT NULL REFERENCES public.profiles (id) ON DELETE CASCADE,
  house_number text,
  status text NOT NULL DEFAULT 'active'
    CHECK (status IN ('active', 'acknowledged')),
  created_at timestamptz NOT NULL DEFAULT now(),
  acknowledged_at timestamptz,
  acknowledged_by uuid REFERENCES public.profiles (id)
);

COMMENT ON TABLE public.emergency_alerts IS
  'Alertas SOS residente → visibles en caseta vía Realtime (MVP v1).';

CREATE INDEX IF NOT EXISTS idx_emergency_alerts_coto_status
  ON public.emergency_alerts (coto_id, status, created_at DESC);

ALTER TABLE public.emergency_alerts ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "emergency_alerts_select_guard" ON public.emergency_alerts;
CREATE POLICY "emergency_alerts_select_guard"
  ON public.emergency_alerts FOR SELECT
  TO authenticated
  USING (
    coto_id = (
      SELECT p.coto_id FROM public.profiles p
      WHERE p.id = auth.uid() AND p.role = 'guard'::public.user_role
    )
    OR coto_id = public.current_user_coto_id()
      AND (SELECT p.role FROM public.profiles p WHERE p.id = auth.uid())
        IN ('admin'::public.user_role, 'coto_admin'::public.user_role)
  );

DROP POLICY IF EXISTS "emergency_alerts_select_resident_own" ON public.emergency_alerts;
CREATE POLICY "emergency_alerts_select_resident_own"
  ON public.emergency_alerts FOR SELECT
  TO authenticated
  USING (resident_id = auth.uid());

DROP POLICY IF EXISTS "emergency_alerts_update_guard" ON public.emergency_alerts;
CREATE POLICY "emergency_alerts_update_guard"
  ON public.emergency_alerts FOR UPDATE
  TO authenticated
  USING (
    coto_id = (
      SELECT p.coto_id FROM public.profiles p
      WHERE p.id = auth.uid() AND p.role = 'guard'::public.user_role
    )
    AND status = 'active'
  )
  WITH CHECK (
    coto_id = (
      SELECT p.coto_id FROM public.profiles p
      WHERE p.id = auth.uid() AND p.role = 'guard'::public.user_role
    )
  );

DO $realtime_emergency$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_publication_tables
    WHERE pubname = 'supabase_realtime'
      AND schemaname = 'public'
      AND tablename = 'emergency_alerts'
  ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.emergency_alerts;
  END IF;
END
$realtime_emergency$;

CREATE OR REPLACE FUNCTION public.report_emergency()
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_role public.user_role;
  v_coto uuid;
  v_house text;
  v_alert_id uuid;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Sesión requerida' USING ERRCODE = '42501';
  END IF;

  SELECT p.role, p.coto_id, COALESCE(pr.house_number, p.house_number, p.claimed_house_number)
  INTO v_role, v_coto, v_house
  FROM public.profiles p
  LEFT JOIN public.properties pr ON pr.id = p.property_id
  WHERE p.id = v_uid;

  IF v_role IS NULL OR v_role <> 'resident'::public.user_role THEN
    RAISE EXCEPTION 'Solo residentes pueden reportar emergencia' USING ERRCODE = '42501';
  END IF;

  INSERT INTO public.emergency_alerts (coto_id, resident_id, house_number, status)
  VALUES (v_coto, v_uid, NULLIF(btrim(v_house), ''), 'active')
  RETURNING id INTO v_alert_id;

  RETURN v_alert_id;
END;
$$;

CREATE OR REPLACE FUNCTION public.acknowledge_emergency(p_alert_id uuid)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO public
AS $$
DECLARE
  v_guard uuid := auth.uid();
  v_phys_coto uuid;
BEGIN
  IF v_guard IS NULL THEN
    RAISE EXCEPTION 'Sesión requerida' USING ERRCODE = '42501';
  END IF;

  SELECT p.coto_id INTO v_phys_coto
  FROM public.profiles p
  WHERE p.id = v_guard AND p.role = 'guard'::public.user_role;

  IF v_phys_coto IS NULL THEN
    RAISE EXCEPTION 'Solo guardias pueden confirmar alertas' USING ERRCODE = '42501';
  END IF;

  UPDATE public.emergency_alerts
  SET
    status = 'acknowledged',
    acknowledged_at = now(),
    acknowledged_by = v_guard
  WHERE id = p_alert_id
    AND coto_id = v_phys_coto
    AND status = 'active';

  RETURN FOUND;
END;
$$;

GRANT EXECUTE ON FUNCTION public.report_emergency() TO authenticated;
GRANT EXECUTE ON FUNCTION public.acknowledge_emergency(uuid) TO authenticated;

-- ---------------------------------------------------------------------------
-- 4) Helper: casa + mora del titular del pase (solo booleano para guardia)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public._guard_visit_house_and_mora(p_resident_id uuid)
RETURNS TABLE (house_number text, is_delinquent boolean)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO public
AS $$
  SELECT
    COALESCE(pr.house_number, p.house_number, p.claimed_house_number),
    COALESCE(pr.is_delinquent, false)
  FROM public.profiles p
  LEFT JOIN public.properties pr ON pr.id = p.property_id
  WHERE p.id = p_resident_id
  LIMIT 1;
$$;

REVOKE ALL ON FUNCTION public._guard_visit_house_and_mora(uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION public._guard_visit_house_and_mora(uuid) FROM anon;

-- ---------------------------------------------------------------------------
-- 5) RPC: detalle de pase para caseta (sin resident_id ni datos de perfil)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_guard_visit_for_security(p_visit_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO public
AS $$
DECLARE
  v_phys_coto uuid;
  v_role public.user_role;
  r public.visits%ROWTYPE;
  v_house text;
  v_mora boolean;
BEGIN
  SELECT p.coto_id, p.role INTO v_phys_coto, v_role
  FROM public.profiles p WHERE p.id = auth.uid();

  IF v_role <> 'guard'::public.user_role THEN
    RAISE EXCEPTION 'Solo guardias' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO r FROM public.visits WHERE id = p_visit_id;
  IF NOT FOUND OR r.coto_id <> v_phys_coto THEN
    RETURN NULL;
  END IF;

  SELECT h.house_number, h.is_delinquent INTO v_house, v_mora
  FROM public._guard_visit_house_and_mora(r.resident_id) h;

  RETURN jsonb_build_object(
    'id', r.id,
    'guest_name', r.guest_name,
    'visit_type', r.visit_type,
    'house_number', v_house,
    'valid_day', r.valid_day,
    'start_time', r.start_time,
    'end_time', r.end_time,
    'valid_until', r.valid_until,
    'status', r.status,
    'usage_mode', r.usage_mode,
    'presence', r.presence,
    'schedule', r.schedule,
    'plates', r.plates,
    'note', r.note,
    'created_at', r.created_at,
    'is_delinquent', COALESCE(v_mora, false)
  );
END;
$$;

-- ---------------------------------------------------------------------------
-- 6) RPC: lista "hoy" para guardia (todos los tipos de visita)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.list_guard_todays_visits()
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO public
AS $$
DECLARE
  v_phys_coto uuid;
  v_role public.user_role;
  v_local_ts timestamptz;
  v_local_date date;
  v_local_dow int;
  v_result jsonb := '[]'::jsonb;
  r public.visits%ROWTYPE;
  v_house text;
  v_mora boolean;
  v_include boolean;
  v_elem jsonb;
  v_weekday int;
  v_start_mins int;
  v_end_mins int;
  v_local_mins int;
  v_in_slot boolean;
BEGIN
  SELECT p.coto_id, p.role INTO v_phys_coto, v_role
  FROM public.profiles p WHERE p.id = auth.uid();

  IF v_role <> 'guard'::public.user_role OR v_phys_coto IS NULL THEN
    RAISE EXCEPTION 'Solo guardias con coto asignado' USING ERRCODE = '42501';
  END IF;

  v_local_ts := timezone('America/Mexico_City', now());
  v_local_date := v_local_ts::date;
  v_local_dow := EXTRACT(DOW FROM v_local_ts)::int;
  v_local_mins := EXTRACT(HOUR FROM v_local_ts)::int * 60 + EXTRACT(MINUTE FROM v_local_ts)::int;

  FOR r IN
    SELECT v.* FROM public.visits v
    WHERE v.coto_id = v_phys_coto AND v.status = 'active'
    ORDER BY v.valid_until ASC
    LIMIT 400
  LOOP
    v_include := false;

    IF r.visit_type = 'frecuente' THEN
      IF r.schedule IS NOT NULL AND jsonb_typeof(r.schedule) = 'array' THEN
        v_in_slot := false;
        FOR v_elem IN SELECT value FROM jsonb_array_elements(r.schedule)
        LOOP
          BEGIN
            v_weekday := (v_elem->>'weekday')::int;
            v_start_mins :=
              split_part(v_elem->>'start', ':', 1)::int * 60 + split_part(v_elem->>'start', ':', 2)::int;
            v_end_mins :=
              split_part(v_elem->>'end', ':', 1)::int * 60 + split_part(v_elem->>'end', ':', 2)::int;
            IF v_weekday = v_local_dow
               AND v_local_mins >= v_start_mins
               AND v_local_mins <= v_end_mins THEN
              v_in_slot := true;
              EXIT;
            END IF;
          EXCEPTION WHEN OTHERS THEN
            CONTINUE;
          END;
        END LOOP;
        v_include := v_in_slot;
      END IF;
    ELSIF r.valid_day IS NOT NULL THEN
      v_include := (r.valid_day = v_local_date);
    ELSE
      v_include := (
        timezone('America/Mexico_City', r.valid_until)::date = v_local_date
        OR r.valid_until >= (v_local_date::timestamp AT TIME ZONE 'America/Mexico_City')
      );
    END IF;

    IF NOT v_include THEN
      CONTINUE;
    END IF;

    SELECT h.house_number, h.is_delinquent INTO v_house, v_mora
    FROM public._guard_visit_house_and_mora(r.resident_id) h;

    v_result := v_result || jsonb_build_array(jsonb_build_object(
      'id', r.id,
      'guest_name', r.guest_name,
      'visit_type', r.visit_type,
      'house_number', v_house,
      'valid_day', r.valid_day,
      'start_time', r.start_time,
      'end_time', r.end_time,
      'valid_until', r.valid_until,
      'usage_mode', r.usage_mode,
      'presence', r.presence,
      'is_delinquent', COALESCE(v_mora, false)
    ));
  END LOOP;

  RETURN v_result;
END;
$$;

-- ---------------------------------------------------------------------------
-- 7) RPC: bitácora guardia (campos mínimos)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.list_guard_visit_log()
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO public
AS $$
DECLARE
  v_phys_coto uuid;
  v_role public.user_role;
  v_result jsonb := '[]'::jsonb;
  r record;
BEGIN
  SELECT p.coto_id, p.role INTO v_phys_coto, v_role
  FROM public.profiles p WHERE p.id = auth.uid();

  IF v_role <> 'guard'::public.user_role OR v_phys_coto IS NULL THEN
    RAISE EXCEPTION 'Solo guardias' USING ERRCODE = '42501';
  END IF;

  FOR r IN
    SELECT
      v.id,
      v.guest_name,
      v.visit_type,
      v.status,
      v.created_at,
      COALESCE(pr.house_number, p.house_number) AS house_number,
      COALESCE(pr.is_delinquent, false) AS is_delinquent
    FROM public.visits v
    JOIN public.profiles p ON p.id = v.resident_id
    LEFT JOIN public.properties pr ON pr.id = p.property_id
    WHERE v.coto_id = v_phys_coto
      AND v.status IN ('used', 'active')
    ORDER BY v.created_at DESC
    LIMIT 200
  LOOP
    v_result := v_result || jsonb_build_array(jsonb_build_object(
      'id', r.id,
      'guest_name', r.guest_name,
      'visit_type', r.visit_type,
      'house_number', r.house_number,
      'status', r.status,
      'created_at', r.created_at,
      'is_delinquent', r.is_delinquent
    ));
  END LOOP;

  RETURN v_result;
END;
$$;

GRANT EXECUTE ON FUNCTION public.get_guard_visit_for_security(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.list_guard_todays_visits() TO authenticated;
GRANT EXECUTE ON FUNCTION public.list_guard_visit_log() TO authenticated;
