# NCoto — Análisis de estado del proyecto

**Propósito:** Documento de handoff para continuar desarrollo, priorizar trabajo y tomar decisiones de producto/técnica.  
**Fecha de análisis:** 2026-07-12  
**Repositorio:** monorepo en `/workspace` (mobile, web, bot, supabase)  
**Regla de lectura:** Priorizar **código** en `mobile/`, `web/`, `bot/`, `supabase/migrations/` sobre documentación interna antigua. Varios `.md` del repo están parcialmente desactualizados.

---

## 1. Resumen ejecutivo

### Qué es NCoto

**NCoto** es una plataforma **multi-tenant** de **control de acceso** para fraccionamientos mexicanos (*cotos*). El valor central del MVP comercial es:

1. **Pases digitales (QR)** para visitantes — residente genera, caseta valida.
2. **Morosidad en tiempo real** — admin marca una unidad en mora y el sistema bloquea creación de visitas + ingreso en caseta.
3. **Privacidad y trazabilidad** — datos aislados por coto (RLS), registro de accesos en base de datos.

**Posicionamiento MVP v1:** acceso + disciplina operativa en caseta. **No** es un ERP completo.

### Stack tecnológico

| Capa | Tecnología | Ubicación |
|------|------------|-----------|
| Base de datos / Auth / Storage / Realtime | **Supabase** (Postgres 17, RLS, Edge Functions, `pg_net`) | `supabase/` |
| App móvil | **Expo 54**, React Native 0.81, **Expo Router 6**, Zod, Vitest | `mobile/` |
| Web | **Next.js 16**, React 19, Tailwind 4 | `web/` |
| Bot / jobs | **Node.js**, Express 5, WhatsApp Web.js o Meta Cloud API, `node-cron` | `bot/` |

### Madurez estimada

| Área | Estado |
|------|--------|
| Núcleo MVP (QR + caseta + mora + admin) | **~70–80%** en código; depende de migraciones y Edge Functions en Supabase remoto |
| Fase 2 (comunicación, push, WhatsApp) | **Parcial** — código existe, no activado comercialmente |
| Fase 3 (pagos, tesorería, deliveries) | **Parcial** — BD + UI ocultas, no para demo v1 |
| Tests automatizados | **Mínimo** — 15 tests unitarios (QR + validación); sin E2E ni CI/CD |
| Documentación interna | **Mixta** — `NCOTO_MVP_SCOPE.md` y `NCOTO_ROADMAP.md` son confiables; `PROJECT_STATUS.md` y `PRODUCT_STATUS_MVP.md` tienen items obsoletos |

### Feature WOW (diferenciador comercial v1)

> **Mora automática que bloquea accesos en tiempo real** — admin toggle → residente no crea visitas → caseta no confirma ingreso.

---

## 2. Arquitectura general

### Estructura del monorepo

```
/workspace/
├── mobile/          # Expo: residente, guardia, admin, mesa directiva
├── web/             # Next.js: caseta web, admin morosidad, tesorería
├── bot/             # WhatsApp proxy + cron paquetería (opcional)
├── supabase/
│   ├── migrations/  # 14 migraciones activas (fuente de verdad del esquema)
│   ├── archive/     # Migraciones antiguas / baseline
│   ├── functions/   # Edge Functions: admin-create-user, push-notifications
│   └── seed-demo.sql
├── scripts/         # setup-env.sh / setup-env.ps1
└── *.md             # Documentación de producto, QA, arquitectura
```

### Patrón arquitectónico

- **Backend-as-a-Service (BaaS):** no hay API REST propia de negocio. Los clientes hablan con PostgREST + RPCs `SECURITY DEFINER`.
- **Multi-tenancy:** cada fila de datos lleva `coto_id`; RLS filtra por `current_user_coto_id()`.
- **Lógica de negocio distribuida:** RLS en Postgres + RPCs + validación en cliente (Zod).
- **Sin paquete shared:** la lógica de QR/validación está **duplicada** entre `mobile/src/features/visits/` y `web/lib/visits/` — riesgo de drift.

### Variables de entorno

| Archivo plantilla | Archivo local (gitignored) | Claves |
|-------------------|---------------------------|--------|
| `mobile/.env.example` | `mobile/.env` | `EXPO_PUBLIC_SUPABASE_URL`, `EXPO_PUBLIC_SUPABASE_ANON_KEY` |
| `web/.env.example` | `web/.env.local` | `NEXT_PUBLIC_SUPABASE_URL`, `NEXT_PUBLIC_SUPABASE_ANON_KEY` |
| `bot/.env.example` | `bot/.env` | `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY`, WhatsApp/Meta, cron |
| `env.template` | — | Lista maestra de todas las variables |

**Crítico:** `service_role` solo en `bot/`. Nunca en mobile ni web.

---

## 3. Base de datos — diseño y estructura

### Fuente de verdad

- **Migraciones activas:** `supabase/migrations/` — **14 archivos** (aplicar en orden cronológico).
- **No confiar en:** `schema_actual.csv` — export parcial, **no incluye** tablas nuevas (`properties`, `payment_submissions`, `announcements`, `coto_finances`, etc.).

### Inventario de migraciones

| Migración | Qué introduce |
|-----------|---------------|
| `20260418120000_rbac_user_role_enum.sql` | Enum `user_role`, RLS en `visits`/`profiles`, `peek_visit_exists_for_security` |
| `20260419120000_superadmin_coto_scope_and_coto_admin.sql` | Rol `coto_admin`, `active_coto_id`, `current_user_coto_id()` |
| `20260420120000_properties_backfill_and_delinquency_rls.sql` | Tabla `properties`, `is_delinquent`, bloqueo INSERT en `visits` |
| `20260421100000_peek_visit_resident_delinquent.sql` | RPC mora para caseta |
| `20260422120000_cotos_banner_image_url.sql` | `cotos.banner_image_url` |
| `20260422140000_realtime_properties.sql` | `properties` en publicación `supabase_realtime` |
| `20260515120000_payment_submissions_and_storage.sql` | `payment_submissions`, bucket `payment-proofs`, Storage RLS |
| `20260516095500_user_role_add_board_member_enum.sql` | Rol `board_member` |
| `20260516100000_board_member_finances_announcements.sql` | `coto_finances`, `announcements`, trigger ingreso al aprobar pago |
| `20260516120000_expo_push_notifications_triggers.sql` | `profiles.expo_push_token`, triggers `pg_net` → Edge Function |
| `20260522120000_announcements_insert_coto_admin.sql` | Permite a `coto_admin` insertar avisos |
| `20260523120000_profile_directory_approval.sql` | `approval_status`, `occupancy_kind`, flujo directorio |
| `20260524120000_profile_onboarding_fields.sql` | `full_name`, `phone`, `claimed_house_number`; nuevos usuarios → `pending` |
| `20260616180000_visit_usage_mode_access_cycles.sql` | **Fase 1.1:** ciclos entrada/salida, `register_visit_access`, `peek_visit_access_action` |

### Diagrama de entidades principales

```mermaid
erDiagram
  cotos ||--o{ profiles : "coto_id"
  cotos ||--o{ properties : "coto_id"
  cotos ||--o{ visits : "coto_id"
  cotos ||--o{ announcements : "coto_id"
  cotos ||--o{ coto_finances : "coto_id"
  profiles ||--o| properties : "property_id"
  profiles ||--o{ visits : "resident_id"
  properties ||--o{ payment_submissions : "property_id"
  visits ||--o{ visit_access_log : "visit_id"
  proxy_sessions ||--o{ proxy_messages : "session_id"
  payment_submissions ||--o| coto_finances : "payment_submission_id"
```

### Tablas clave

#### `public.cotos` — Raíz del tenant
- `id`, `name`, `slug`, `banner_image_url`, timestamps
- Superadmin (`admin`) puede SELECT todos; demás roles solo su coto

#### `public.profiles` — Perfil de usuario (1:1 con `auth.users`)
- `coto_id`, `role` (enum `user_role`), `display_name`, `property_id`, `house_number`
- Superadmin: `active_coto_id` para cambiar contexto de coto
- Onboarding: `full_name`, `phone`, `claimed_house_number`, `approval_status`, `occupancy_kind`, `email`
- Push: `expo_push_token`
- **Trigger `handle_new_user_profile()`:** al registrarse, crea perfil en coto default `00000000-0000-4000-8000-000000000001` con status `pending`

#### `public.properties` — Unidad inmobiliaria (casa/lote)
- `house_number`, `is_delinquent`, `display_label`
- Unique: `(coto_id, lower(house_number))`
- **Fuente de verdad de morosidad:** `is_delinquent` (no hay tabla `property_status` separada)

#### `public.visits` — Pases de visita
- `guest_name`, `visit_type`, `status`, `valid_until`, `valid_day`, `schedule` (jsonb)
- Paquetería: `ingreso_confirmado_at`, `package_followup_sent_at`, `tenant_package_received`
- Fase 1.1: `usage_mode` (`single_use`|`cycle`), `presence` (`outside`|`inside`), `start_time`, `end_time`
- FK: `resident_id` → profiles, `coto_id` → cotos

#### `public.residents` — Directorio legacy
- Aún usado para backfill; vinculado vía `property_id`
- Coexiste con `profiles` — carga cognitiva adicional

#### Finanzas y comunicación (Fase 3, ya en BD)
- `payment_submissions` — residente sube comprobante, admin aprueba/rechaza
- `coto_finances` — ingreso automático al aprobar pago + gastos manuales
- `announcements` — avisos con categoría y audiencia

#### Proxy / entregas (parcial)
- `proxy_sessions`, `proxy_messages` — relay WhatsApp guardia↔residente
- `deliveries`, `package_followup_prompts`, `logs` — paquetería
- **Sin UI móvil/web** para `deliveries`

#### Interno
- `ncoto_internal.push_edge_config` — URL webhook + secrets para push (no expuesto vía API)

### Enums (`public`)

| Enum | Valores |
|------|---------|
| `user_role` | `resident`, `guard`, `admin`, `coto_admin`, `board_member` |
| `payment_submission_status` | `pending`, `approved`, `rejected` |
| `coto_finance_entry_type` | `payment_income`, `manual_expense` |
| `announcement_category` | `general`, `seguridad`, `proveedor` |
| `announcement_audience` | `all`, `residents`, `guards`, `admins`, `board_members` |
| `profile_approval_status` | `pending`, `approved`, `rejected` |
| `occupancy_kind` | `owner`, `tenant` |
| `visit_usage_mode` | `single_use`, `cycle` |
| `visit_presence` | `outside`, `inside` |
| `visit_access_event` | `entry`, `exit` |

### RPCs y funciones críticas

| Función | Propósito |
|---------|-----------|
| `current_user_coto_id()` | Tenant efectivo (superadmin usa `active_coto_id`) |
| `current_user_property_is_delinquent()` | Mora del residente autenticado |
| `peek_visit_resident_is_delinquent(uuid)` | Caseta: mora del titular del pase |
| `peek_visit_exists_for_security(uuid)` | Caseta: visita pertenece al coto físico del guardia |
| `peek_visit_access_action(uuid)` | **Fase 1.1:** decisión unificada (mora, horario, entrada/salida) |
| `register_visit_access(uuid, plates, note)` | **Fase 1.1:** registrar entrada/salida |
| `mark_visit_used(uuid)` | Legacy single-shot; aún existe como fallback |
| `backfill_properties_from_residents()` | Vinculación idempotente properties ↔ residents |

### RLS — Patrón general

- **Default:** `coto_id = current_user_coto_id()` en tablas tenant
- **`visits`:** residente ve propias; guardia ve todas del coto; INSERT bloqueado si moroso
- **`properties`:** SELECT tenant; UPDATE solo admin/coto_admin (toggle mora)
- **`profiles`:** tenant-scoped; admins actualizan otros en su coto; trigger jerarquía de roles
- **`payment_submissions`:** residente propio; admin/coto_admin por coto
- **`announcements`:** SELECT filtrado por audiencia; INSERT admin/coto_admin/guard/board_member
- **`coto_finances`:** SELECT/INSERT admin/coto_admin/board_member
- **Storage `payment-proofs`:** upload a `{uid}/...`; lectura admin
- **RPCs guardia:** usan `coto_id` **físico** del guardia, no `active_coto_id` del superadmin

### Edge Functions

| Función | Estado documentado | Notas |
|---------|-------------------|-------|
| `admin-create-user` | ✅ Desplegada | Crea usuario Auth + actualiza perfil con checks de rol/coto |
| `push-notifications` | ❌ No desplegada | Requiere `PUSH_NOTIFICATIONS_WEBHOOK_SECRET` + fila en `ncoto_internal.push_edge_config` |

### Seed de demo

- `supabase/seed-demo.sql` — coto demo + casas 10 y 20
- **No crea usuarios Auth** — deben crearse manualmente en Dashboard

---

## 4. La aplicación — features activas hoy

### 4.1 Autenticación y onboarding

| Feature | Ubicación | Estado |
|---------|-----------|--------|
| Login email/contraseña | `mobile/app/(auth)/login.tsx` | ✅ Activo |
| Auto-registro | `mobile/app/(auth)/register.tsx` | ✅ Activo |
| Onboarding (nombre, teléfono, casa, owner/tenant) | `mobile/app/(auth)/onboarding.tsx` | ✅ Activo |
| Cola de aprobación admin | `mobile/app/(auth)/waiting.tsx` | ✅ Activo |
| Routing por rol | `mobile/app/index.tsx` | ✅ Activo |

**Flujo de roles en `index.tsx`:**
- `admin` / `coto_admin` → `/(admin)`
- `guard` → `/(security)`
- Todo lo demás (incl. `board_member`) → `/(resident)`

### 4.2 Residente — app móvil (`mobile/app/(resident)/`)

| Pantalla | Feature | MVP v1 |
|----------|---------|--------|
| `index.tsx` | Home: banner, QR pases, compartir, banner mora, botón emergencia | ✅ (emergencia solo UI) |
| `visits.tsx` | Crear pases: eventual, frecuente, servicio, paquetería | ✅ |
| `visit/[id].tsx` | Detalle + QR | ✅ |
| `profile.tsx` | "Mi casa", estado mora | ✅ |
| `users.tsx` | Gestión usuarios | ✅ (tab oculta) |
| `payments.tsx` | Subir comprobante de pago | ❌ Oculto — Fase 3 |
| `treasury.tsx` | Tesorería mesa directiva | ❌ Oculto — Fase 3 |

**QR:** `mobile/src/features/visits/qr.ts` — JSON → Base64, validación Zod v1/v2  
**Realtime:** suscripción a `properties` para actualizar mora al instante  
**Bloqueo mora:** UI + RLS impiden crear visitas si `is_delinquent=true`

### 4.3 Guardia / caseta

#### Web — canal principal de demo (`web/guardia/scan`)

| Feature | Estado |
|---------|--------|
| Lector HID (escáner USB) | ✅ |
| Lista "visitas previstas hoy" | ✅ |
| Bloqueo mora (modal) | ✅ |
| Edición placas / nota | ✅ |
| Entrada/salida vía `registerVisitAccess` | ✅ (requiere migración Fase 1.1) |

#### Móvil (`mobile/app/(security)/`)

| Pantalla | Feature | Estado |
|----------|---------|--------|
| `index.tsx` | Escaneo cámara QR | ✅ |
| `[id].tsx` | Validación, mora, entrada/salida | ✅ |
| `logs.tsx` | Bitácora visitas usadas/activas | ✅ |
| `chat.tsx` | Proxy WhatsApp | ⚠️ Parcial — fetch al bot comentado |

### 4.4 Administrador

#### Móvil (`mobile/app/(admin)/`)

| Tab | Feature | Visible en demo |
|-----|---------|-----------------|
| `index.tsx` | Panel morosidad — toggle por casa + Realtime | ✅ |
| `directory.tsx` | Aprobar/rechazar residentes pendientes | ✅ |
| `users.tsx` | Alta usuarios (Edge Function), roles, selector coto | ✅ |
| `announcements.tsx` | Publicar avisos | ❌ Oculto — Fase 2 |
| `pending_payments.tsx` | Aprobar comprobantes | ❌ Oculto — Fase 3 |

#### Web (`web/admin/dashboard`)

| Feature | Estado |
|---------|--------|
| Panel morosidad (paridad con móvil) | ✅ |

### 4.5 Mesa directiva (`board_member`)

| Feature | Ubicación | Estado |
|---------|-----------|--------|
| Tesorería móvil | `(resident)/treasury.tsx` (tab oculta) | Código listo, no demo v1 |
| Tesorería web | `web/mesa/tesoreria` | Código listo, no demo v1 |

**Nota:** `board_member` entra por shell de residente; tab tesorería solo visible si rol coincide.

### 4.6 Superadmin multi-coto

- `SuperCotoSelector.tsx` — actualiza `profiles.active_coto_id`
- `CotoScopeContext.tsx` — `effectiveCotoId`, `scopeVersion` para refetch

### 4.7 Bot (`bot/`)

| Componente | Estado |
|------------|--------|
| WhatsApp Web.js o Meta Cloud API | Parcial |
| Proxy guardia↔residente | Parcial — sin URL configurada en móvil |
| Cron paquetería EOD | Implementado |
| Webhook Meta inbound | Skeleton — TODO en `webhook.ts` |

### 4.8 Push notifications

| Capa | Estado |
|------|--------|
| Cliente: registro `expo_push_token` | ✅ |
| Triggers BD → Edge Function | ✅ en migración |
| Edge Function desplegada | ❌ |
| Config `push_edge_config` | ❌ Pendiente |

### 4.9 Tests existentes

- **15 tests unitarios** en `mobile/src/features/visits/__tests__/` (QR + validación temporal)
- `tsc` mobile/bot: ✅
- `next build` web: ✅
- `expo lint`: ✅ 0 errores
- **Sin E2E**, **sin CI/CD** (no hay `.github/workflows`)

---

## 5. Alcance MVP v1 (congelado)

**Documento maestro:** `NCOTO_MVP_SCOPE.md` (congelado 2026-06-01)

### Incluido en MVP v1 (prometible y demostrable)

| Rol | Capacidades |
|-----|-------------|
| **Residente** | Login, crear pase QR, ver/compartir QR, bloqueo mora, perfil básico, onboarding opcional |
| **Guardia** | Validar QR (web principal), lista hoy, bloqueo mora, placas, bitácora móvil |
| **Admin** | Toggle mora, efecto Realtime, directorio aprobación, alta usuarios, selector coto |
| **Plataforma** | Multi-tenant RLS, roles, auditoría básica (`visit_access_log`) |

### Explícitamente NO incluido en MVP v1 (aunque exista código)

| Módulo | Decisión comercial |
|--------|-------------------|
| Push notifications | Roadmap Fase 2 |
| WhatsApp / bot / chat | Roadmap Fase 2 |
| Emergencia con alerta caseta | Roadmap Fase 2 |
| Comprobantes de pago | Roadmap Fase 3 |
| Tesorería / `board_member` | Roadmap Fase 3 |
| Avisos / announcements | Roadmap Fase 2 |
| Módulo `deliveries` | Roadmap Fase 3 |
| ERP / portal web completo | Fuera de visión actual |
| IA, Uber, reconciliación bancaria | Roadmap largo plazo |

### Criterio "MVP terminado"

Ver checklist completo en `NCOTO_MVP_SCOPE.md` sección "Definición oficial". Resumen:

- [ ] Residente crea pase y muestra QR
- [ ] Caseta web valida ingreso
- [ ] Mora E2E: admin toggle → bloqueo residente + caseta
- [ ] Tres roles demo probados
- [ ] Builds sin error (`tsc`, `next build`)
- [ ] Demo 10 min ensayada (`NCOTO_DEMO_FLOW.md`)

---

## 6. Roadmap futuro

**Documento:** `NCOTO_ROADMAP.md`

### Fase 2 — Operación avanzada (post-piloto)

| Feature | Prioridad | Dependencias |
|---------|-----------|--------------|
| Push notifications | P1 | Deploy función, `push_edge_config`, EAS `projectId` |
| Avisos / announcements | P1 | Tab admin existe; pulir UX |
| WhatsApp proxy | P1 | Bot estable, `EXPO_PUBLIC_BOT_URL`, sesión WA |
| Seguimiento paquetería EOD | P2 | Bot + cron |
| Emergencia (alerta caseta) | P2 | Nueva RPC/tabla + notificación |
| Lista "hoy" en app guardia móvil | P3 | Paridad con web |
| Catálogo proveedores editable | P3 | Nueva tabla + UI |

### Fase 3 — Ecosistema completo

| Feature | Prioridad | Notas |
|---------|-----------|-------|
| Comprobantes de pago + aprobación | P1 | Código + BD listos |
| Tesorería / `coto_finances` | P2 | Trigger ingreso al aprobar pago |
| Partner Admin multi-coto | P2 | Diseño en `ROLES_AND_PERMISSIONS.md` |
| Módulo `deliveries` | P3 | Solo BD hoy |
| Portal web administrativo | P2 | Next.js dashboards |
| Reconciliación bancaria, IA, Uber | P3–P4 | No iniciado |

### Implementado parcial — activar cuando corresponda

| Módulo en repo | Qué falta |
|----------------|-----------|
| `push-notifications` + triggers | Desplegar + config BD + probar dispositivo |
| `bot/` + `(security)/chat.tsx` | URL bot, sesión WA, descomentar `guard-reply` |
| `(admin)/announcements.tsx` | Solo comunicación in-app (sin push hasta F2) |
| `EmergencyConfirmControl` | Backend real |
| `(resident)/payments.tsx`, tesorería | Bucket confirmado, piloto financiero |
| Fase 1.1 entry/exit | Confirmar migración `20260616180000_*` en remoto |

---

## 7. Bugs, riesgos y problemas conocidos

### Alta severidad

| # | Problema | Evidencia | Impacto |
|---|----------|-----------|---------|
| B1 | **Emergencia sin backend** — botón muestra éxito pero no alerta caseta | `mobile/app/(resident)/index.tsx` — `Alert.alert("Pronto conectaremos el aviso automático a caseta.")` | Si se pulsa en demo, expectativa rota |
| B2 | **Migración Fase 1.1 posiblemente no aplicada en remoto** | Header en `20260616180000_*`: "no aplicar en producción sin revisión"; clientes ya llaman `peek_visit_access_action` / `register_visit_access` | Caseta falla si RPCs no existen |
| B3 | **Coto default requerido para registro** | `handle_new_user_profile()` exige UUID `00000000-0000-4000-8000-000000000001` | Registro falla si coto no existe |
| B4 | **Smoke tests E2E manuales pendientes** | `NCOTO_TECH_STABILIZATION.md` — C1–C7 sin confirmar | Demo puede fallar en vivo |

### Media severidad

| # | Problema | Evidencia |
|---|----------|-----------|
| B5 | Chat no llega a WhatsApp | `mobile/app/(security)/chat.tsx` — `fetch('http://TU_BOT_URL/guard-reply')` comentado |
| B6 | Webhook Meta incompleto | `bot/src/webhook.ts:31` — `TODO: extraer from/text y llamar ProxyService` |
| B7 | Push no funcionará sin deploy | Edge `push-notifications` ❌ desplegada |
| B8 | `board_member` en shell residente | `index.tsx` no tiene ruta dedicada; tesorería en tab oculta |
| B9 | Documentación desactualizada | `PRODUCT_STATUS_MVP.md` dice que no hay panel mora admin, announcements, mora móvil guardia — **todo implementado** |

### Baja severidad

| # | Problema | Evidencia |
|---|----------|-----------|
| B10 | `console.log` debug en producción | `mobile/app/(resident)/index.tsx:155` |
| B11 | Grupo `(tabs)/` legacy huérfano | Declara `scan` pero no existe `scan.tsx`; no en flujo auth |
| B12 | Validación QR duplicada mobile/web | Riesgo de drift entre `validation.ts` |
| B13 | `mark_visit_used` legacy aún en repos | Fallback en `repo.ts:377`; consolidar post Fase 1.1 |

### Riesgos de demo (sin refactor)

| Riesgo | Mitigación |
|--------|------------|
| Realtime `properties` no publicado | Verificar Dashboard Supabase; refresh manual como Plan B |
| Residente sin `property_id` | Vincular en approve directorio |
| Superadmin sin `active_coto_id` | Seleccionar coto antes de demo |
| Emergencia pulsada accidentalmente | No demostrar; decir "roadmap Fase 2" |

---

## 8. Pendientes operativos

### Críticos pre-demo (de `NCOTO_TECH_STABILIZATION.md`)

| ID | Tarea | Estado |
|----|-------|--------|
| C1 | Seed datos demo repetibles | ⚠️ Pendiente |
| C2 | Smoke test manual guión `NCOTO_DEMO_FLOW.md` | ⚠️ Pendiente |
| C3 | Mismo Supabase en mobile + web `.env` | Verificar |
| C4 | Caseta web `/guardia/scan` en laptop demo | Verificar |
| C5 | Mora E2E admin → residente → caseta | Verificar |
| C6 | Realtime `properties` en proyecto remoto | Verificar |
| C7 | Visitante demo con visita activa hoy | Verificar |

### Backlog de producto (`PROJECT_STATUS.md`)

- [ ] Bot: degradar/bloquear WhatsApp cuando unidad en mora
- [ ] Emergencia móvil → backend
- [ ] Push notifications (opcional)
- [ ] Tests E2E automatizados
- [ ] Ampliar validación placas vehiculares

### Verificación remota Supabase

Confirmar en proyecto remoto:

- [ ] **14/14 migraciones** aplicadas (doc antiguo dice 13/13 — hay una más: Fase 1.1)
- [ ] Edge `admin-create-user` desplegada
- [ ] Edge `push-notifications` — no requerida v1
- [ ] Realtime publication incluye `properties`
- [ ] Bucket `payment-proofs` — solo si se activa pagos
- [ ] Coto seed `00000000-0000-4000-8000-000000000001` existe

### Features ocultas en demo (no borrar, no navegar)

| UI | Ruta | Fase |
|----|------|------|
| Pagos residente | `(resident)/payments` | 3 |
| Tesorería | `(resident)/treasury` | 3 |
| Pagos admin | `(admin)/pending_payments` | 3 |
| Alertas | `(admin)/announcements` | 2 |
| Chat guardia | `(security)/chat` | 2 |
| Emergencia long-press | `(resident)/index` | 2 |
| Mesa tesorería web | `/mesa/tesoreria` | 3 |

---

## 9. Áreas mejorables

### Arquitectura

1. **Paquete shared `@ncoto/shared`** — unificar QR, Zod schemas, validación entre mobile y web.
2. **Consolidar APIs de acceso** — deprecar `mark_visit_used` tras rollout Fase 1.1; solo `register_visit_access`.
3. **Eliminar `(tabs)/` legacy** — confunde onboarding de devs.
4. **Unificar `residents` + `profiles`** — dos modelos de persona; documentar o migrar.
5. **Documentar contratos RPC** — catálogo central de funciones `peek_*` y `register_*`.

### Seguridad

1. **CORS en Edge Function** — `admin-create-user` permite `Access-Control-Allow-Origin: *`.
2. **Bot endpoints** — `/request-contact` sin autenticación; `/jobs/paqueteria-followup` solo si `CRON_HTTP_SECRET`.
3. **RLS con subqueries a `profiles`** — monitorear performance a escala.
4. **Estrategia coto en registro** — hoy todos van a UUID fijo; producción necesita lógica por deployment/invitación.

### Performance

1. **Realtime subscriptions** — verificar unsubscribe en unmount (admin index lo hace).
2. **Lista "hoy" en web** — carga y filtra client-side; paginar en cotos grandes.
3. **CI/CD** — solo 15 tests unitarios; agregar pipeline mínimo pre-release.

### Producto / UX

1. **Paridad guardia móvil vs web** — web tiene "previstas hoy"; móvil tiene bitácora distinta.
2. **Emergencia no bloqueada por mora** — decisión de producto a revisar.
3. **Deep links a tabs ocultas** — pagos/tesorería accesibles si se conoce la ruta.
4. **`board_member` sin shell propio** — confuso para mesa directiva.

### Documentación

Actualizar estos archivos (tienen claims obsoletos):

- `PROJECT_STATUS.md` — marcar admin mora, announcements, guard mora como hechos
- `PRODUCT_STATUS_MVP.md` — varios items "no implementado" ya están en código
- `ROLES_AND_PERMISSIONS.md` — dice que `announcements.tsx` no existe (sí existe)
- `MVP_ARCHITECTURE_AUDIT.md` — landing web ya tiene links (parcialmente corregido)

---

## 10. Mapa de rutas

### Mobile (`mobile/app/`)

```
index.tsx                 → router por rol
(auth)/                   → login, register, onboarding, waiting
(resident)/               → index, visits, profile (+ hidden: payments, treasury, users)
(security)/               → scan, logs (+ hidden: [id], chat)
(admin)/                  → morosidad, directory, users (+ hidden: announcements, pending_payments)
(board)/                  → redirect stub
(tabs)/                   → legacy Expo template (HUÉRFANO — no usar)
visit/[id].tsx            → detalle visita compartido
```

### Web (`web/app/`)

```
page.tsx                  → landing con links a caseta y admin
guardia/scan/page.tsx     → caseta (canal demo principal)
admin/dashboard/page.tsx  → morosidad admin
mesa/tesoreria/page.tsx   → tesorería board_member (Fase 3)
```

---

## 11. Roles y permisos

| Rol BD | Shell app | Capacidades principales |
|--------|-----------|------------------------|
| `resident` | `(resident)` | Visitas, QR, perfil, mora UI |
| `guard` | `(security)` | Escanear, validar, bitácora |
| `admin` | `(admin)` | Todo + selector multi-coto (`active_coto_id`) |
| `coto_admin` | `(admin)` | Admin de un coto; no asigna `admin`/`coto_admin` |
| `board_member` | `(resident)` | + tesorería (tab oculta) |

**No existe aún:** Partner Admin, Inquilino, Delegado — diseño en `ROLES_AND_PERMISSIONS.md`.

---

## 12. Recomendaciones para continuar

### Si el objetivo es **cerrar MVP v1 y hacer demo/piloto**

1. Verificar Supabase remoto: 14 migraciones, Realtime, seed, usuarios demo.
2. Ejecutar checklist C1–C7 de `NCOTO_TECH_STABILIZATION.md`.
3. Ensayar `NCOTO_DEMO_FLOW.md` (10 min) al menos 2 veces.
4. **No tocar** push, bot, emergencia, pagos — congelado comercialmente.
5. Confirmar si migración Fase 1.1 (`20260616180000_*`) se aplica o se pospone (clientes ya la usan).

### Si el objetivo es **Fase 2 (post-piloto)**

1. Backend emergencia (RPC + notificación caseta).
2. Deploy `push-notifications` + config BD.
3. Conectar bot: `EXPO_PUBLIC_BOT_URL`, descomentar `guard-reply`, sesión WhatsApp.
4. Pulir `announcements` para comunicación in-app.
5. Paridad "lista hoy" en guardia móvil.

### Si el objetivo es **Fase 3 (finanzas)**

1. Confirmar bucket `payment-proofs` en remoto.
2. Piloto con `(resident)/payments` + `(admin)/pending_payments`.
3. Activar tesorería para `board_member`.
4. Feature flags para no exponer accidentalmente en demo v1.

### Si el objetivo es **deuda técnica**

1. Crear `@ncoto/shared` con QR + validación.
2. Limpiar `(tabs)/` legacy.
3. Actualizar docs obsoletos.
4. Agregar CI mínimo (tsc + vitest + next build).
5. E2E manual → automatizado (Playwright web + Detox mobile).

---

## 13. Índice de documentación del repo

| Archivo | Uso | Confiabilidad |
|---------|-----|---------------|
| `NCOTO_MVP_SCOPE.md` | Alcance congelado v1 | ✅ Alta |
| `NCOTO_ROADMAP.md` | Fases 2 y 3 | ✅ Alta |
| `NCOTO_TECH_STABILIZATION.md` | Checklist pre-demo | ✅ Alta |
| `NCOTO_DEMO_FLOW.md` | Guión demo 10 min | ✅ Alta |
| `NCOTO_POSITIONING.md` | Pitch comercial | ✅ Alta |
| `MVP_ARCHITECTURE_AUDIT.md` | Auditoría arquitectura | ⚠️ Parcialmente desactualizado |
| `ROLES_AND_PERMISSIONS.md` | RBAC + diseño futuro | ⚠️ Algunos items obsoletos |
| `PROJECT_STATUS.md` | Backlog vivo | ⚠️ Actualizar |
| `PRODUCT_STATUS_MVP.md` | Auditoría código | ⚠️ Varios claims incorrectos |
| `README.md` | Setup y comandos | ✅ Alta |
| `env.template` | Variables de entorno | ✅ Alta |

---

## 14. Comandos útiles

```bash
# Setup env
./scripts/setup-env.sh

# Mobile
cd mobile && npm install && npx expo start
cd mobile && npx tsc --noEmit
cd mobile && npm test

# Web
cd web && npm install && npm run dev
cd web && npm run build

# Bot (opcional)
cd bot && npm install && npm start

# Supabase (requiere CLI + login)
supabase db push
supabase functions deploy admin-create-user
```

---

## 15. Preguntas abiertas para decidir

1. ¿Se aplica la migración Fase 1.1 (`20260616180000_*`) en remoto o se revierte el cliente a `mark_visit_used`?
2. ¿El piloto usará auto-registro + directorio o solo usuarios pre-creados?
3. ¿Cuándo se promueve comercialmente Fase 2 (push/WhatsApp) vs Fase 3 (pagos)?
4. ¿Se necesita Partner Admin antes del segundo coto en producción?
5. ¿Se invierte en paquete shared o se acepta duplicación hasta post-piloto?

---

*Documento generado por análisis estático del repositorio. Validar estado de Supabase remoto, Edge Functions y buckets antes de cualquier demo o despliegue a producción.*
