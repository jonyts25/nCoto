-- Fase 1 Avisos: políticas UPDATE/DELETE en announcements.
-- Publisher original o admin/coto_admin del mismo coto pueden editar/archivar.
-- Scoping: coto_id = current_user_coto_id() (mismo patrón que SELECT/INSERT).

DROP POLICY IF EXISTS "announcements_update_publishers_or_admin" ON public.announcements;
CREATE POLICY "announcements_update_publishers_or_admin"
  ON public.announcements FOR UPDATE
  TO authenticated
  USING (
    coto_id = public.current_user_coto_id()
    AND (
      (SELECT p.role FROM public.profiles p WHERE p.id = auth.uid()) IN (
        'admin'::public.user_role,
        'coto_admin'::public.user_role
      )
      OR (
        created_by = auth.uid()
        AND (SELECT p.role FROM public.profiles p WHERE p.id = auth.uid()) IN (
          'admin'::public.user_role,
          'coto_admin'::public.user_role,
          'guard'::public.user_role,
          'board_member'::public.user_role
        )
      )
    )
  )
  WITH CHECK (
    coto_id = public.current_user_coto_id()
    AND (
      (SELECT p.role FROM public.profiles p WHERE p.id = auth.uid()) IN (
        'admin'::public.user_role,
        'coto_admin'::public.user_role
      )
      OR created_by = auth.uid()
    )
  );

DROP POLICY IF EXISTS "announcements_delete_publishers_or_admin" ON public.announcements;
CREATE POLICY "announcements_delete_publishers_or_admin"
  ON public.announcements FOR DELETE
  TO authenticated
  USING (
    coto_id = public.current_user_coto_id()
    AND (
      (SELECT p.role FROM public.profiles p WHERE p.id = auth.uid()) IN (
        'admin'::public.user_role,
        'coto_admin'::public.user_role
      )
      OR (
        created_by = auth.uid()
        AND (SELECT p.role FROM public.profiles p WHERE p.id = auth.uid()) IN (
          'admin'::public.user_role,
          'coto_admin'::public.user_role,
          'guard'::public.user_role,
          'board_member'::public.user_role
        )
      )
    )
  );

COMMENT ON POLICY "announcements_update_publishers_or_admin" ON public.announcements IS
  'Editar aviso: admin/coto_admin del coto, o autor original si sigue siendo publisher del coto.';

COMMENT ON POLICY "announcements_delete_publishers_or_admin" ON public.announcements IS
  'Archivar/eliminar aviso: admin/coto_admin del coto, o autor original si sigue siendo publisher del coto.';

CREATE OR REPLACE FUNCTION public.announcements_set_updated_at()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO public
AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_announcements_updated_at ON public.announcements;
CREATE TRIGGER trg_announcements_updated_at
  BEFORE UPDATE ON public.announcements
  FOR EACH ROW
  EXECUTE FUNCTION public.announcements_set_updated_at();

GRANT UPDATE, DELETE ON public.announcements TO authenticated;
