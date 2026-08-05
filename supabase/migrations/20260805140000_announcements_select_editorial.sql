-- Fase 2 Avisos: lectura editorial sin filtro de vigencia (activo/archivado/programado).
-- Complementa announcements_select_tenant (feed con ventana starts_at/ends_at).
-- admin/coto_admin ven todo el coto; publishers ven sus propios avisos para editar/archivar.

DROP POLICY IF EXISTS "announcements_select_editorial" ON public.announcements;
CREATE POLICY "announcements_select_editorial"
  ON public.announcements FOR SELECT
  TO authenticated
  USING (
    coto_id = public.current_user_coto_id()
    AND (
      (SELECT p.role FROM public.profiles p WHERE p.id = auth.uid()) IN (
        'admin'::public.user_role,
        'coto_admin'::public.user_role
      )
      OR created_by = auth.uid()
    )
  );

COMMENT ON POLICY "announcements_select_editorial" ON public.announcements IS
  'Listado editorial: admin/coto_admin (todo el coto) o autor (sus avisos), sin filtro de fechas.';
