# NCoto — Auditoría técnica de módulos congelados

**Fecha:** 2026-08-05  
**Alcance:** Diagnóstico únicamente (sin cambios de código ni de `NCOTO_MVP_SCOPE.md`).  
**Fuentes revisadas:** `mobile/`, `web/`, `supabase/migrations/`.

**Metodología:** Se verificó lectura/escritura real desde UI hacia Supabase, no solo existencia de tablas. Las rutas ocultas (`href: null` en Expo Router) cuentan como implementación parcial para el criterio “vendible”.

**Contexto:** El MVP v1 está congelado (`NCOTO_MVP_SCOPE.md`). Estos cuatro módulos existen en código pero no se prometen comercialmente. Este documento evalúa qué tan cerca está cada uno de ser **vendible** (no ERP completo).

---

## Resumen ejecutivo

| Módulo | % vendible estimado | Esfuerzo | ¿Descongelar o reconstruir? |
|--------|---------------------|----------|----------------------------|
| Comprobantes de pago + Storage | ~70–80 % | **M** | **Descongelar primero** |
| Avisos / announcements con audiencias | ~40 % | **M** | **Descongelar** (BD/RLS ya valen) |
| Mesa directiva + tab Tesorería | ~60 % (sin UX de rol) | **S–M** | **Descongelar** (cableado de navegación) |
| Finanzas avanzadas | ~30 % | **L** | **Descongelar incrementalmente**; reconciliación/ledger por unidad = fase 2 |

**Orden sugerido comercial:** Comprobantes → Mesa/Tesorería → Avisos → Finanzas profundas.

---

## Criterios transversales “vendible”

| Criterio | Comprobantes | Avisos | Mesa + Tesorería | Finanzas avanzadas |
|----------|--------------|--------|------------------|-------------------|
| **Estado de cuenta por unidad** | Solo mora binaria (`properties.is_delinquent`); lista de comprobantes propios sin saldo | — | Saldo solo a nivel **coto** | No hay ledger por casa |
| **Ingresos/egresos con categorías** | No (solo comprobantes) | — | Egreso manual sin categoría | 2 tipos enum; sin categorías |
| **Export Excel/PDF** | ❌ | ❌ | ❌ | ❌ |
| **Muro / notificaciones avisos** | Push roto (misma infra) | Sin muro; push roto | — | — |

---

## Riesgos RLS prioritarios al descongelar

1. **Storage `payment_proofs_select_admin`:** lectura global cross-tenant para admins — **corregir antes de producción multi-coto**.
2. **`announcements`:** sin UPDATE/DELETE — admins no pueden corregir avisos erróneos vía API.
3. **`coto_finances`:** ledger append-only; errores de egreso no tienen reversión en RLS.
4. **Push:** triggers silenciosos si falta config — riesgo de prometer notificaciones que no llegan.
5. **`board_member` en flujo residente:** `visits_insert` no excluye el rol; mesa podría crear visitas si tiene `property_id` — posible fuga de producto.

---

## 1. Comprobantes de pago + Storage

> **Scope:** marcado como “Implementado”. **Veredicto:** el código lo confirma para el flujo core; falta hardening comercial.

### Ubicación exacta

| Capa | Rutas |
|------|--------|
| **BD + RLS + Storage** | `supabase/migrations/20260515120000_payment_submissions_and_storage.sql` — tabla `payment_submissions`, enum `payment_submission_status`, bucket `payment-proofs` |
| **Push al aprobar/rechazar** | `supabase/migrations/20260516120000_expo_push_notifications_triggers.sql` + `supabase/functions/push-notifications/index.ts` |
| **Mobile residente** | `mobile/app/(resident)/payments.tsx`, `mobile/src/features/payments/repo.ts` |
| **Mobile admin** | `mobile/app/(admin)/pending_payments.tsx`, `mobile/src/features/admin/paymentsRepo.ts` |
| **Web admin** | `web/components/admin/PendingPaymentsSection.tsx`, `web/lib/admin/paymentsRepo.ts`, integrado en `web/components/admin/CotoPropertiesDashboard.tsx` → `/admin/dashboard` |
| **Navegación** | Enlace desde `mobile/app/(resident)/profile.tsx`; admin desde `mobile/app/(admin)/index.tsx`. Tabs `payments` / `pending_payments` con **`href: null`** (ocultos) |

### Estado real

CRUD funcional de punta a punta para el flujo core:

1. Residente sube imagen → Storage (`payment-proofs`) → fila `pending`.
2. Admin ve imagen (signed URL) → aprueba/rechaza.
3. Al aprobar: `properties.is_delinquent = false`.

**No es placeholder.**

### Tabla por componente

| Componente | Estado actual | Falta para vendible | Riesgo RLS | Esfuerzo |
|------------|---------------|---------------------|------------|----------|
| Subida residente (galería + Storage + INSERT) | ✅ E2E en mobile | Cámara directa, reintento si falla upload, validación de monto mínimo si el coto lo exige | INSERT acotado a `property_id` del perfil y rol `resident` — sólido | **S** |
| Bucket `payment-proofs` | ✅ Políticas INSERT/SELECT por carpeta `uid` | Confirmar bucket en remoto (no verificado en runtime en `MVP_VERIFICATION_REPORT.md`) | **`payment_proofs_select_admin` no filtra por coto**: cualquier `admin`/`coto_admin` puede leer comprobantes de **todos** los cotos | **S** (fix RLS Storage) |
| Bandeja admin (mobile + web) | ✅ Solo `pending`; imagen + aprobar/rechazar | Historial aprobados/rechazados; exigir monto al aprobar si se usará tesorería; quitar mora solo si corresponde (hoy siempre al aprobar) | SELECT/UPDATE admin scoped por `current_user_coto_id()` — bien | **M** |
| Estado de cuenta por unidad | ❌ Solo `is_delinquent` en “Mi casa” | Vista con saldo/histórico por casa: no hay tabla de cargos; montos vendrían de `payment_submissions` (y futuros cargos manuales) — hoy no existe | N/A | **M** |
| Ingreso automático por pago | ⚠️ Trigger en `20260516100000` (módulo finanzas) | Si el residente no pone monto, **no se crea ingreso** (`amount <= 0` → skip). Sin UI que lo explique al admin | Trigger INSERT sujeto a RLS del admin que aprueba — diseño correcto pero frágil sin monto | **S** (validación UX) |
| Notificación al residente | ⚠️ Trigger + Edge Function en repo | **`push-notifications` no desplegada**; `ncoto_internal.push_edge_config` probablemente vacía. Cliente sí registra token (`PushTokenRegistrar`) | Push usa service role en Edge Function — OK si se despliega | **S–M** (ops) |
| Exportación Excel/PDF | ❌ No existe | Cualquier export básico de comprobantes por periodo/unidad | N/A | **M** |

### Esfuerzo global del módulo: **M**

E2E casi listo; falta historial, estado de cuenta lite, fix RLS Storage, push ops.

### Veredicto (1 línea)

**Descongelar primero** — ~70–80 % del flujo vendible ya está cableado; reconstruir sería más lento que terminar lo existente.

---

## 2. Avisos / announcements con audiencias

> **Scope:** marcado como “Implementado”. **Veredicto:** **sobreestimado** — falta muro del residente, notificaciones operativas y CRUD completo.

### Ubicación exacta

| Capa | Rutas |
|------|--------|
| **BD + RLS** | `supabase/migrations/20260516100000_board_member_finances_announcements.sql` — tabla `announcements`, enums `announcement_category`, `announcement_audience` |
| **Fix INSERT coto_admin** | `supabase/migrations/20260522120000_announcements_insert_coto_admin.sql` |
| **Push on INSERT** | `supabase/migrations/20260516120000_expo_push_notifications_triggers.sql` + `supabase/functions/push-notifications/index.ts` |
| **Mobile publicación** | `mobile/app/(admin)/announcements.tsx`, `mobile/src/features/admin/announcementsRepo.ts` |
| **Web** | ❌ Sin UI de avisos |
| **Residente / guardia** | ❌ Sin pantalla que lea `announcements` |

### Estado real

- Backend + publicación admin **parcial**.
- La UI mapea “prioridad” (urgente / mantenimiento / general) a `category` + `audience` (`all` / `residents`).
- **No hay selector de audiencia** pese al enum completo (`guards`, `admins`, `board_members`).
- Solo INSERT + listado en pantalla admin; sin UPDATE/DELETE en BD ni UI.
- Tab admin oculto (`href: null`).

### Tabla por componente

| Componente | Estado actual | Falta para vendible | Riesgo RLS | Esfuerzo |
|------------|---------------|---------------------|------------|----------|
| Tabla + audiencias (BD) | ✅ Enum + política SELECT por rol/audiencia | Políticas UPDATE/DELETE para editar/archivar avisos | SELECT bien segmentado; INSERT solo publishers del coto | **S** (políticas) |
| CRUD publicación | ⚠️ Create + list (admin/coto_admin) | Editar, archivar, programar `ends_at`, elegir audiencia explícita; tab oculto (`href: null`) | `canPublish` incluye guard/board pero **`canView` solo admin/coto_admin** — guard/board no tienen pantalla | **M** |
| Muro residente / caseta | ❌ RLS permite SELECT a resident/guard, **cero UI** | Feed en inicio residente; opcional panel caseta web/móvil | Lectura filtrada por audiencia — OK en diseño | **M** |
| Notificación (push / in-app) | ⚠️ Infra lista, **no operativa** | Desplegar Edge Function + config BD; handler in-app al abrir notificación; fallback in-app sin push | Misma cadena rota que pagos | **M** |
| Estados de cuenta / finanzas / export | ❌ N/A en este módulo | — | — | — |

### Esfuerzo global del módulo: **M**

BD/RLS ~60 %; falta muro residente, CRUD editorial, audiencia UI, push.

### Veredicto (1 línea)

**Descongelar** (no reconstruir): el modelo de datos y RLS de lectura están; el gap principal es **UI consumidor + notificaciones + CRUD editorial**.

---

## 3. Mesa directiva (`board_member`) + tab Tesorería

> **Scope:** marcado como “Implementado”. **Veredicto:** **parcial** — backend + pantallas sí; producto mesa directiva no vendible sin navegación y UX de rol.

### Ubicación exacta

| Capa | Rutas |
|------|--------|
| **Rol enum** | `supabase/migrations/20260516095500_user_role_add_board_member_enum.sql` |
| **RLS perfiles + finanzas** | `supabase/migrations/20260516100000_board_member_finances_announcements.sql` |
| **Alta de rol** | `mobile/src/features/profiles/UsersManagementScreen.tsx`, `supabase/functions/admin-create-user/index.ts` |
| **Mobile tesorería** | `mobile/app/(resident)/treasury.tsx`, `mobile/src/features/board/treasuryRepo.ts` |
| **Web tesorería** | `web/app/mesa/tesoreria/page.tsx`, `web/components/board/BoardTreasuryClient.tsx`, `web/lib/board/treasuryRepo.ts` |
| **Routing board** | `mobile/app/(board)/_layout.tsx` redirige a `/(resident)`; `mobile/app/index.tsx` **no distingue** `board_member` → cae en flujo residente |
| **Tab Tesorería** | `mobile/app/(resident)/_layout.tsx` — pantalla existe pero **`href: null`** (no visible en tab bar) |

### Estado real

- Rol asignable y pantallas de tesorería (saldo + movimientos + egreso manual) funcionales **si se navega manualmente** a `/(resident)/treasury` o `/mesa/tesoreria`.
- **No hay tab visible** ni enlace en perfil para `board_member`.
- El miembro de mesa ve la app de residente (visitas, emergencia, etc.) sin UX dedicada.

**Discrepancia documentada:** `MVP_VERIFICATION_REPORT.md` indica “tab visible en `(resident)/_layout`”; en código el tab tiene `href: null`.

### Tabla por componente

| Componente | Estado actual | Falta para vendible | Riesgo RLS | Esfuerzo |
|------------|---------------|---------------------|------------|----------|
| Rol `board_member` | ✅ Enum, alta admin/coto_admin, trigger anti-cambio de roles | Documentación operativa; seed demo mesa | `profiles_enforce_role_change` bloquea auto-ascenso — OK | **S** |
| Tab / navegación Tesorería | ❌ Tab oculto; sin `router.push` a treasury | Mostrar tab solo para `board_member`; enlace en perfil; home simplificado (sin visitas si no aplica) | N/A | **S** |
| Vista tesorería mobile | ✅ Saldo + movimientos + egreso | Realtime opcional; enlace a comprobantes aprobados | SELECT/INSERT `coto_finances` para admin/coto_admin/board — OK | **S** |
| Vista tesorería web | ✅ Login + rol check + mismas funciones | Paridad con mobile; link desde materiales comerciales | Mismo RLS | **S** |
| Publicar avisos (mesa) | ⚠️ RLS permite INSERT | Sin UI (bloqueado por pantalla admin) | INSERT OK; UX rota | **S** (reutilizar avisos) |
| Estado de cuenta / export | ❌ Solo saldo **del coto**, no por unidad | Fuera de scope mesa unless transparencia agregada | N/A | **M** (si se pide) |

### Esfuerzo global del módulo: **S–M**

Pantallas hechas; falta navegación, UX rol, enlaces.

### Veredicto (1 línea)

**Descongelar primero** — es sobre todo **cableado de navegación y UX de rol**; reconstruir desde cero sería más lento que habilitar lo ya escrito.

---

## 4. Finanzas avanzadas (tesorería, reconciliación, ingreso automático por pago)

> **Scope:** marcado como “Implementado parcial”. **Veredicto:** **correcto.**

### Ubicación exacta

| Capa | Rutas |
|------|--------|
| **BD** | `supabase/migrations/20260516100000_board_member_finances_announcements.sql` — tabla `coto_finances`, enum `coto_finance_entry_type`, trigger `coto_finances_on_payment_approved` |
| **Repos/UI** | Mismos que módulo 3 + efecto lateral en `approvePaymentSubmission` (mora, no finanzas directa) |
| **Reconciliación** | ❌ **No existe** en código ni migraciones |
| **Web admin finanzas** | ❌ Admin tiene RLS de lectura en `coto_finances` pero **sin pantalla** |

### Estado real

Libro mayor **muy simple** a nivel coto:

- Ingresos automáticos al aprobar comprobante (con monto > 0).
- Egresos manuales sin categorías.
- Sin reconciliación bancaria, sin cargos periódicos por unidad, sin edición/borrado de movimientos (solo INSERT en RLS — intencional tipo ledger).

### Tabla por componente

| Componente | Estado actual | Falta para vendible | Riesgo RLS | Esfuerzo |
|------------|---------------|---------------------|------------|----------|
| Registro ingresos/egresos | ⚠️ 2 tipos fijos; egreso manual CRUD | Categorías de egreso; ingresos manuales; cargos periódicos por unidad; vista admin además de mesa | Solo SELECT/INSERT; sin UPDATE/DELETE — audit-friendly pero sin correcciones | **L** |
| Ingreso automático por pago | ⚠️ Trigger post-aprobación | UNIQUE en `payment_submission_id`; exigir monto; manejo reproceso/reversión | Trigger no es SECURITY DEFINER; depende de sesión admin — funciona pero sin tests | **M** |
| Reconciliación | ❌ | Importe estado bancario vs movimientos; marcar conciliados | N/A — feature nueva | **L** |
| Estado de cuenta por unidad | ❌ | Tabla/vista `property_charges` + pagos aplicados; saldo = cargos − pagos aprobados | Habría que diseñar RLS por unidad | **L** |
| Reportes exportables | ❌ | CSV/Excel de movimientos y morosidad por periodo | N/A | **M** |
| Tesorería (UI) | ⚠️ Solo board (mobile/web) | Panel admin con mismo ledger; filtros por fecha/tipo | RLS ya incluye admin/coto_admin en SELECT | **M** |

### Esfuerzo global del módulo: **L**

Reconciliación y estado de cuenta por unidad son greenfield; lo demás extiende comprobantes + `coto_finances`.

### Veredicto (1 línea)

**Descongelar incrementalmente** sobre `coto_finances` + comprobantes; **reconciliación y ledger por unidad** conviene tratarlas como fase 2 nueva, no “terminar lo congelado”.

---

## Discrepancias con `NCOTO_MVP_SCOPE.md`

| Ítem en scope | Lo encontrado en código |
|---------------|-------------------------|
| Comprobantes “Implementado” | ✅ Confirmado (flujo E2E) |
| Avisos “Implementado” | ⚠️ Sobreestimado — sin muro residente ni push operativo |
| Mesa directiva “Implementado” | ⚠️ Parcial — tab Tesorería oculto, sin UX de rol |
| Finanzas “Implementado parcial” | ✅ Correcto |
| Migraciones “13/13” | El repo tiene **16** migraciones locales (snapshot anterior; las de estos módulos están presentes) |

---

## Referencias

- `NCOTO_MVP_SCOPE.md` — alcance congelado MVP v1
- `MVP_VERIFICATION_REPORT.md` — verificación E2E y estado de push/bucket
- `ROLES_AND_PERMISSIONS.md` — roles del sistema

---

*Documento generado por auditoría técnica. No modifica el congelamiento comercial del MVP v1.*
