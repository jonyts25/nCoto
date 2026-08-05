# Resumen para Claude — Avisos Fase 2 (NCoto)

Repo: https://github.com/jonyts25/nCoto (C mayúscula)
Rama: main
PR mergeado: #8 — feat(announcements): Fase 2 UI + descongelamiento comercial
Commit aproximado: 7122115 (después de git pull origin main)

---

## Contexto previo (ya estaba hecho antes de Fase 2)

PR #7 mergeó Avisos Fase 1: políticas UPDATE y DELETE en la tabla announcements, trigger updated_at, y diagnóstico de que push comparte infraestructura con comprobantes de pago (misma Edge Function push-notifications, misma fila ncoto_internal.push_edge_config, trigger trg_push_on_announcement_insert en INSERT). La migración 20260805130000 ya fue aplicada por el usuario en Supabase remoto.

Antes de Avisos, también estaban mergeados PR #3 (auditoría), #4 (comprobantes), #5 (mesa/tesorería), #6 (doc de fases), #7 (avisos Fase 1). Todos existen en GitHub en jonyts25/nCoto — no en minúsculas ncoto.

---

## Qué se hizo en Avisos Fase 2 (PR #8)

Se completó el módulo de avisos a nivel vendible en la app móvil y se descongeló comercialmente en NCOTO_MVP_SCOPE.md.

Tabs visibles: se quitó href null del tab Avisos en admin. Se añadió tab Avisos en residente (incluye board_member que usa el mismo layout) y en guardia (security). Icono megaphone-outline.

Muro de lectura: pantalla compartida AnnouncementFeedScreen usada en (resident)/announcements y (security)/announcements. Lista avisos vigentes según RLS y audiencia del rol. Orden: fijados primero, luego por fecha. Pull to refresh.

Leído/no leído: la BD no tiene tabla de lecturas. Se implementó estado local con AsyncStorage por dispositivo. Está documentado como limitación — no prometer sincronización entre dispositivos.

CRUD admin: se reescribió (admin)/announcements.tsx. Crear aviso con título, cuerpo, categoría (general/seguridad/proveedor), audiencia, opción fijar. Editar en modal. Archivar poniendo ends_at a ahora. Eliminar con DELETE. Listado con filtros activos, archivados, todos. Usa políticas UPDATE/DELETE de Fase 1.

Selector de audiencia: expone el enum real announcement_audience — all, residents, guards, admins, board_members. Limitación explícita: no hay segmentación por torre, sección ni unidad; solo por rol.

Migración nueva: 20260805140000_announcements_select_editorial.sql — política SELECT editorial para que admin/coto_admin (y autores) vean avisos archivados/programados sin el filtro de fechas del feed. Pendiente aplicar en Supabase remoto si aún no se hizo.

Repo compartido: mobile/src/features/announcements/repo.ts, constants.ts, readState.ts, AnnouncementFeedScreen.tsx. El admin/announcementsRepo.ts ahora reexporta desde ahí.

Push: no se tocó configuración ni ncoto_internal.push_edge_config. El trigger INSERT ya existía. Push sigue pendiente de ops manual (igual que comprobantes). En scope queda explícito: no prometer push en demo.

Documentación actualizada: NCOTO_MVP_SCOPE.md mueve Avisos a incluido (descongelado 2026-08-05) en residente, guardia y admin. Push de avisos marcado pendiente ops. NCOTO_MODULOS_DESCONGELAMIENTO_FASES.md marca Avisos Fase 1 y Fase 2 como hechas. PENDIENTES_FASE2.md actualizado.

Verificación: npx tsc --noEmit en mobile OK. npm run build en web OK.

---

## Qué NO se hizo (fuera de scope)

No se tocó comprobantes ni tesorería. No hay UI web de avisos. No encuestas ni tickets. No se configuró push_edge_config. No se añadió tabla de lecturas en BD. No segmentación por torre.

---

## Pendiente para el usuario

1. git pull origin main en clone local de jonyts25/nCoto
2. Aplicar en Supabase SQL Editor: supabase/migrations/20260805140000_announcements_select_editorial.sql (si no está aplicada)
3. Configurar push cuando quiera: un solo setup de push_edge_config + deploy Edge Function sirve para comprobantes y avisos

---

## Cómo verificar en 30 segundos

git pull origin main
ls mobile/app/(resident)/announcements.tsx
ls supabase/migrations/20260805140000_announcements_select_editorial.sql
grep "Descongelado 2026-08-05" NCOTO_MVP_SCOPE.md
gh pr list --state all

Debe mostrar PR #8 MERGED y Avisos en scope incluido.
