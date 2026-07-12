-- Allow Auth Dashboard / admin creates without registration_code.
-- App self-signup still requires a valid code via raw_user_meta_data.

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
    -- Admin/Dashboard seed: no metadata → coto demo por defecto
    target_coto := '00000000-0000-4000-8000-000000000001'::uuid;
  ELSE
    SELECT c.id INTO target_coto
    FROM public.cotos c
    WHERE lower(btrim(c.registration_code)) = lower(reg_code)
    LIMIT 1;

    IF target_coto IS NULL THEN
      RAISE EXCEPTION 'Código de fraccionamiento inválido. Verifica con administración.'
        USING ERRCODE = 'P0001';
    END IF;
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
