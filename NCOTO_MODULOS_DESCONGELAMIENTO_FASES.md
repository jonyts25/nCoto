# NCoto — Fases de descongelamiento de módulos

**Última actualización:** 2026-08-05 (Avisos Fase 2 + descongelamiento comercial)  
**Alcance comercial maestro:** `NCOTO_MVP_SCOPE.md`  
**Auditoría inicial:** `NCOTO_MODULOS_CONGELADOS_AUDIT.md`  
**Pendientes operativos:** `PENDIENTES_FASE2.md`

Este documento registra el **avance por fases** de los módulos que estaban congelados en MVP v1. Cada módulo sigue la regla: **confirmar Fase 1 (seguridad / diagnóstico) antes de Fase 2 (vendible en producto)**.

---

## Resumen ejecutivo

| Módulo | Fase 1 | Fase 2 | Scope comercial | PR |
|--------|--------|--------|-----------------|-----|
| Auditoría 4 módulos congelados | ✅ Hecho | — | Solo diagnóstico | [#3](https://github.com/jonyts25/nCoto/pull/3) |
| Comprobantes de pago + Storage | ✅ Hecho | ✅ Hecho | Descongelado 2026-08-05 | [#4](https://github.com/jonyts25/nCoto/pull/4) |
| Mesa directiva + Tesorería | ✅ Hecho | ✅ Hecho | Descongelado 2026-08-05 | [#5](https://github.com/jonyts25/nCoto/pull/5) |
| Avisos / announcements | ✅ Hecho | ✅ Hecho | Descongelado 2026-08-05 | [#8](https://github.com/jonyts25/nCoto/pull/8) |
| Finanzas avanzadas | ⏸ Pendiente | ⏸ Pendiente | Congelado | — |

| — | Push comprobantes + avisos: config BD con placeholders — **pendiente usuario** (infra compartida) |

---

## Cronología

| Fecha | Hito |
|-------|------|
| 2026-06-01 | Congelamiento comercial MVP v1 (`NCOTO_MVP_SCOPE.md`) |
| 2026-08-05 | Auditoría técnica de 4 módulos congelados |
| 2026-08-05 | Comprobantes: Fase 1 (RLS Storage) + Fase 2 (vendible) mergeados |
| 2026-08-05 | Mesa directiva + Tesorería: Fase 1 (investigación) + Fase 2 (cableado) mergeados |
| 2026-08-05 | Scope sync: `NCOTO_MVP_SCOPE.md` alineado con descongelamiento PR #4/#5 |
| 2026-08-05 | Avisos Fase 2: UI (tabs, muro, CRUD, audiencia) + scope descongelado |

---

## 0. Auditoría de módulos congelados

**Estado:** ✅ Completada (solo análisis, sin cambios de código ni scope).

**Entregable:** `NCOTO_MODULOS_CONGELADOS_AUDIT.md`  
**PR:** #3 — mergeado en `main`

**Conclusión principal:** orden sugerido comercial → Comprobantes → Mesa/Tesorería → Avisos → Finanzas profundas.

**Riesgos RLS prioritarios identificados:**

1. Storage `payment_proofs_select_admin` — lectura cross-tenant → **corregido en Fase 1 comprobantes**
2. Push silencioso si falta config Edge → **pendiente operación**
3. `board_member` + `visits_insert` — investigado en Fase 1 mesa → **no requiere cambio RLS**
4. `announcements` UPDATE/DELETE → **corregido Fase 1 avisos**; SELECT editorial Fase 2
5. `coto_finances` append-only → **documentado; sin cambio en esta iteración**

---

## 1. Comprobantes de pago + Storage

**Decisión comercial:** descongelado **2026-08-05** (`NCOTO_MVP_SCOPE.md`)  
**PR:** #4 — `cursor/payment-proofs-rls-fix-85cd` — mergeado en `main`

### Fase 1 — Seguridad (RLS Storage)

**Objetivo:** corregir lectura cross-tenant de comprobantes por admins.

| Item | Estado |
|------|--------|
| Política `payment_proofs_select_admin` acotada a coto efectivo | ✅ |
| Migración versionada | ✅ `supabase/migrations/20260805120000_payment_proofs_storage_admin_coto_scope.sql` |
| Aplicada en Supabase remoto (SQL Editor) | ✅ Confirmado por usuario |

**Criterio de cierre Fase 1:** ningún `admin`/`coto_admin` puede leer comprobantes de otro coto vía Storage.

### Fase 2 — Vendible en producto

**Objetivo:** flujo comercial completo residente → admin → historial/export.

| Item | Estado | Notas |
|------|--------|-------|
| Validación monto obligatorio en subida residente | ✅ | Columna `cotos.require_payment_amount` (default `true`) |
| Tabs visibles: Pagos (residente) + Pendientes (admin) | ✅ | `mobile/app/(resident)/_layout.tsx`, `mobile/app/(admin)/_layout.tsx` |
| Historial admin aprobados/rechazados (mobile) | ✅ | `mobile/app/(admin)/pending_payments.tsx` |
| Historial + bandeja (web) | ✅ | `web/components/admin/PendingPaymentsSection.tsx` |
| Export CSV por periodo | ✅ | `web/lib/admin/paymentsExport.ts` |
| Script documentado deploy push | ✅ | `scripts/setup-push-notifications.sh` |
| Push al aprobar/rechazar en dispositivo real | ⏸ | Ver [Push comprobantes](#push-comprobantes-config-bd) |

**Migraciones Fase 2:**

- `supabase/migrations/20260805120100_cotos_require_payment_amount.sql`

**Archivos de código principales:**

| Capa | Rutas |
|------|--------|
| Residente mobile | `mobile/app/(resident)/payments.tsx`, `mobile/src/features/payments/repo.ts` |
| Admin mobile | `mobile/app/(admin)/pending_payments.tsx`, `mobile/src/features/admin/paymentsRepo.ts` |
| Admin web | `web/components/admin/PendingPaymentsSection.tsx`, `web/lib/admin/paymentsRepo.ts`, `web/lib/admin/paymentsExport.ts` |
| Cotos config | `mobile/src/features/cotos/repo.ts` |

**Verificación local (2026-08-05):** `npx tsc --noEmit` en `mobile/` OK; `npm run build` en `web/` OK.

**Opcional — paridad historial migraciones CLI:** INSERT en `supabase_migrations.schema_migrations` para `20260805120000` y `20260805120100` si se usa `supabase db push` en remoto.

---

## 2. Mesa directiva (`board_member`) + Tesorería

**Decisión comercial:** descongelado **2026-08-05** (`NCOTO_MVP_SCOPE.md`)  
**PR:** #5 — `cursor/board-treasury-wiring-85cd` — mergeado en `main`

### Fase 1 — Investigación (seguridad / producto)

**Objetivo:** validar si `board_member` sin `property_id` puede abusar de `visits_insert`.

| Hallazgo | Conclusión |
|----------|------------|
| `board_member` no está obligado a tener `property_id` | NULL permitido — diseño intencional |
| `visits_insert_tenant` exige `resident_id = auth.uid()` | No puede crear visitas a nombre de otro residente |
| Tabla `visits` no hace match por `property_id` en INSERT | No aplica filtro adicional por unidad |
| Board sin unidad puede crear **sus propias** visitas | Comportamiento aceptable; **no es bug de seguridad** |

**Criterio de cierre Fase 1:** no modificar política `visits_insert` en esta iteración.

### Fase 2 — Cableado de navegación (vendible)

**Objetivo:** mesa directiva y admins acceden a tesorería desde la app y web sin rutas ocultas.

| Item | Estado | Notas |
|------|--------|-------|
| Tab Tesorería visible para `board_member` | ✅ | `mobile/app/(resident)/_layout.tsx` |
| Tab Tesorería visible para `admin` / `coto_admin` | ✅ | Mismo layout |
| Enlace Tesorería en perfil residente | ✅ | `mobile/app/(resident)/profile.tsx` |
| Pantalla tesorería: acceso ampliado admin/coto_admin | ✅ | `mobile/app/(resident)/treasury.tsx` |
| Comentario routing: board usa flujo `(resident)` | ✅ | `mobile/app/index.tsx` |
| Web `/mesa/tesoreria` para admin/coto_admin/board | ✅ | `web/components/board/BoardTreasuryClient.tsx` |
| Superadmin usa `active_coto_id` en web | ✅ | Mismo componente |

**Archivos de código principales:**

| Capa | Rutas |
|------|--------|
| Navegación mobile | `mobile/app/(resident)/_layout.tsx`, `mobile/app/(resident)/profile.tsx`, `mobile/app/index.tsx` |
| Tesorería mobile | `mobile/app/(resident)/treasury.tsx`, `mobile/src/features/board/treasuryRepo.ts` |
| Tesorería web | `web/app/mesa/tesoreria/page.tsx`, `web/components/board/BoardTreasuryClient.tsx`, `web/lib/board/treasuryRepo.ts` |

**Sin migraciones SQL** en este módulo (solo cableado UI + scope).

**Verificación local (2026-08-05):** `tsc` mobile OK; `npm run build` web OK.

---

## 3. Avisos / announcements

**Decisión comercial:** descongelado **2026-08-05** (`NCOTO_MVP_SCOPE.md`)  
**PR Fase 1:** [#7](https://github.com/jonyts25/nCoto/pull/7) — UPDATE/DELETE RLS  
**PR Fase 2:** [#8](https://github.com/jonyts25/nCoto/pull/8) — UI + scope

### Fase 1 — Políticas UPDATE/DELETE + diagnóstico push

| Item | Estado | Notas |
|------|--------|-------|
| Política UPDATE / DELETE | ✅ | `20260805130000_announcements_update_delete_policies.sql` |
| Aplicada en Supabase remoto | ✅ | Confirmado 2026-08-05 |
| Trigger push INSERT (`trg_push_on_announcement_insert`) | ✅ | Ya existía en `20260516120000`; comparte Edge Function con comprobantes |

**PR:** #7 — mergeado en `main`

### Fase 2 — Vendible en producto

| Item | Estado | Notas |
|------|--------|-------|
| Tab Avisos visible (admin) | ✅ | `mobile/app/(admin)/_layout.tsx` |
| Tab Avisos visible (residente / board) | ✅ | `mobile/app/(resident)/_layout.tsx` |
| Tab Avisos visible (guardia) | ✅ | `mobile/app/(security)/_layout.tsx` |
| Muro residente/guardia | ✅ | `AnnouncementFeedScreen` + `(resident)/announcements`, `(security)/announcements` |
| CRUD admin (crear, editar, archivar, eliminar) | ✅ | `mobile/app/(admin)/announcements.tsx` |
| Selector audiencia (enum por rol) | ✅ | `all`, `residents`, `guards`, `admins`, `board_members` — **sin torre/sección** |
| Leído/no leído | ⚠️ Local | AsyncStorage por dispositivo — **sin tabla en BD** |
| SELECT editorial (activo/archivado) | ✅ | `20260805140000_announcements_select_editorial.sql` |
| Push al publicar en dispositivo | ⏸ | Config ops pendiente (`push_edge_config`) |

**Limitaciones documentadas (no prometer):**

- Audiencia = enum por **rol**, no por torre/unidad/sección.
- Estado leído = **solo local** al dispositivo.
- Push = infra lista; config manual pendiente.

**Migraciones Fase 2:**

- `supabase/migrations/20260805140000_announcements_select_editorial.sql`

**Archivos principales:**

| Capa | Rutas |
|------|--------|
| Repo compartido | `mobile/src/features/announcements/repo.ts`, `constants.ts`, `readState.ts` |
| Muro | `mobile/src/features/announcements/AnnouncementFeedScreen.tsx` |
| Admin CRUD | `mobile/app/(admin)/announcements.tsx` |

**Verificación local (2026-08-05):** `npx tsc --noEmit` mobile OK; `npm run build` web OK.

**Referencia:** `NCOTO_MODULOS_CONGELADOS_AUDIT.md` §2.

---

## 4. Finanzas avanzadas — no iniciado

**Estado comercial:** congelado — reconciliación, ledger por unidad, categorías, export PDF/Excel fuera de v1.

**Trabajo estimado:** esfuerzo **L** — descongelar incrementalmente después de comprobantes + tesorería básica.

**Referencia:** `NCOTO_MODULOS_CONGELADOS_AUDIT.md` §4.

---

## Operación transversal

### Push compartido (comprobantes + avisos)

**Diagnóstico Fase 1 Avisos (2026-08-05):** comprobantes y avisos **comparten la misma infraestructura**. No hace falta wiring adicional para avisos.

| Capa | Comprobantes | Avisos |
|------|--------------|--------|
| Config BD | `ncoto_internal.push_edge_config` (1 fila) | **Misma** |
| Cola | `ncoto_internal.enqueue_push_notification()` vía `pg_net` | **Misma** |
| Edge Function | `supabase/functions/push-notifications/index.ts` | **Misma** |
| Secreto | `PUSH_NOTIFICATIONS_WEBHOOK_SECRET` | **Mismo** |
| Trigger SQL | `trg_push_on_payment_submission_status` → `{kind: 'payment_submission', id, status}` | `trg_push_on_announcement_insert` → `{kind: 'announcement', id}` |
| Handler Edge | `handlePaymentById()` — 1 token (residente autor del comprobante) | `handleAnnouncementByRow()` — tokens filtrados por `audience` + `coto_id` |

**Implicaciones:**

1. **Un solo deploy + un solo UPDATE en `push_edge_config` habilita push de comprobantes y de avisos.**
2. Avisos solo disparan push en **INSERT** (no en UPDATE/DELETE). Editar o archivar un aviso no reenvía notificación — comportamiento actual aceptable para Fase 1.
3. El bloqueo actual (placeholders en `push_edge_config` + Edge Function sin desplegar) afecta **ambos** módulos por igual.
4. La Edge Function también acepta payloads formato Database Webhook (`table: announcements`, `type: INSERT`) además del formato compacto de triggers — compatibilidad futura sin cambios.

**Pasos para cerrar (una vez, sirve para ambos):** ver [§ Push comprobantes](#push-comprobantes-config-bd).

### Push comprobantes (config BD)

**Estado:** ⏸ Pendiente — bloquea notificación al residente al aprobar/rechazar comprobante.

**Problema:** `ncoto_internal.push_edge_config` contiene placeholders literales (`TU_PROJECT_REF`, `TU_SUPABASE_…`, etc.) en lugar de valores reales.

**Pasos para cerrar:**

1. Desplegar Edge Function: `scripts/setup-push-notifications.sh` (requiere Supabase CLI + `supabase link`).
2. Configurar secreto `PUSH_NOTIFICATIONS_WEBHOOK_SECRET` en Dashboard → Edge Functions.
3. Ejecutar UPDATE en SQL Editor con URL, anon key y webhook secret reales (plantilla en el script).
4. Probar: aprobar/rechazar comprobante con residente que tenga `expo_push_token` registrado.

**Nota:** triggers en BD ya están listos desde `20260516120000_expo_push_notifications_triggers.sql`. El trigger de avisos usa la misma función de cola.

### Supabase remoto — comprobantes (checklist usuario)

| Paso | Descripción | Estado |
|------|-------------|--------|
| 1 | RLS Storage admin scoped por coto | ✅ |
| 2 | Columna `require_payment_amount` | ✅ |
| 3 | Bucket `payment-proofs` privado | ✅ |
| 4 | Políticas Storage residente/admin | ✅ |
| 5 | Config push real + prueba dispositivo | ⏸ |

---

## Cómo actualizar este documento

Al completar una fase:

1. Marcar la fila en **Resumen ejecutivo** y la tabla de fase correspondiente.
2. Si descongelas comercialmente, actualizar **`NCOTO_MVP_SCOPE.md`** (fecha + tablas incluidas / excluidas).
3. Si queda trabajo operativo (push, migraciones CLI), reflejarlo en **`PENDIENTES_FASE2.md`** § Operación.
4. Registrar PR, rama y fecha en **Cronología**.

**Regla de producto:** no marcar Fase 2 como ✅ vendible si push u otro requisito explícito del criterio de cierre sigue ⏸ — usar nota en la fila.

---

## Referencias cruzadas

| Documento | Uso |
|-----------|-----|
| `NCOTO_MVP_SCOPE.md` | Qué se promete comercialmente |
| `NCOTO_MODULOS_CONGELADOS_AUDIT.md` | Diagnóstico detallado pre-descongelamiento |
| `PENDIENTES_FASE2.md` | Backlog Fase 2/3 no MVP + operación |
| `NCOTO_ROADMAP.md` | Priorización futura |
| `scripts/setup-push-notifications.sh` | Deploy y SQL de config push |
| `scripts/verify-supabase-production.sql` | Verificación remota opcional |

---

*Mantenido por el equipo de producto/ingeniería. Cambios de fase requieren PR y alineación con `NCOTO_MVP_SCOPE.md`.*
