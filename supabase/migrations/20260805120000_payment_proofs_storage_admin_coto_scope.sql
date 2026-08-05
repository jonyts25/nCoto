-- Fix cross-tenant leak: payment_proofs_select_admin must scope Storage reads to the
-- admin's effective coto (same tenant boundary as payment_submissions_select_admin_coto).
--
-- Object paths are {auth.uid()}/{uuid}.ext — the first segment is the resident who uploaded.
-- Previously any admin/coto_admin could SELECT all objects in payment-proofs globally.

DROP POLICY IF EXISTS "payment_proofs_select_admin" ON storage.objects;

CREATE POLICY "payment_proofs_select_admin"
  ON storage.objects FOR SELECT
  TO authenticated
  USING (
    bucket_id = 'payment-proofs'
    AND (SELECT p.role FROM public.profiles p WHERE p.id = auth.uid()) IN (
      'admin'::public.user_role,
      'coto_admin'::public.user_role
    )
    AND EXISTS (
      SELECT 1
      FROM public.profiles resident_pr
      WHERE resident_pr.id = split_part(name, '/', 1)::uuid
        AND resident_pr.coto_id = public.current_user_coto_id()
    )
  );

COMMENT ON POLICY "payment_proofs_select_admin" ON storage.objects IS
  'Admin/coto_admin: leer comprobantes solo de usuarios (carpeta uid) del coto efectivo (current_user_coto_id).';
