# NCoto — Estado del proyecto

Documento vivo para alinear alcance, stack y backlog. Actualizado tras cierre MVP v1 (2026-07-12).

---

## Misión del proyecto

**Gestión residencial multi-tenant:** plataforma para fraccionamientos (*cotos*) que centraliza acceso de visitantes (pases QR), operación en caseta (web + móvil), morosidad por unidad y onboarding de vecinos — con aislamiento por `coto_id` y roles en base de datos.

---

## Características implementadas (MVP v1)

- [x] **Autenticación y perfiles** — Supabase Auth, `profiles`, roles RBAC, multi-tenant RLS, superadmin con `active_coto_id`.
- [x] **Registro por código de coto** — `cotos.registration_code` + trigger `handle_new_user_profile` (sin UUID fijo).
- [x] **Visitas y QR** — Tipos eventual/frecuente/servicio/paquetería, QR v2, Fase 1.1 `register_visit_access` / `peek_visit_access_action`.
- [x] **Morosidad** — `properties.is_delinquent`, Realtime, bloqueo residente + caseta (web y móvil).
- [x] **Admin morosidad** — Panel móvil `(admin)/index` + web `/admin/dashboard`.
- [x] **Directorio** — Aprobación/rechazo residentes `(admin)/directory`.
- [x] **Caseta web** — HID, lista hoy (todos los tipos), mora, placas, emergencias Realtime.
- [x] **Caseta móvil** — Cámara, lista hoy, validación con mora vía `peek_visit_access_action`.
- [x] **Emergencia MVP** — `emergency_alerts` + `report_emergency()` + panel caseta (sin push/WhatsApp).
- [x] **Datos guardia filtrados** — RPCs `list_guard_todays_visits`, `get_guard_visit_for_security`, `list_guard_visit_log`.
- [x] **UX residente** — Botón principal “Registrar visita”; historial secundario.
- [x] **Seed demo** — 2 cotos, propiedades, visitas (`seed-demo.sql` + `DEMO_CREDENTIALS.md`).
- [x] **Alta usuarios** — Edge Function `admin-create-user` vía `invoke`.

## Fuera de MVP v1 (código existe, congelado)

- [ ] Push notifications — ver `PENDIENTES_FASE2.md`
- [ ] WhatsApp / bot proxy
- [ ] Pagos / tesorería / avisos
- [ ] UI `deliveries`

---

## Stack tecnológico

| Capa | Tecnología |
|------|------------|
| Backend / datos | Supabase (Postgres 17, RLS, Edge Functions, Realtime) |
| App móvil | Expo 54 + Expo Router |
| Web | Next.js 16 |
| Bot | Node.js / Express (opcional) |

---

## Próximos pasos

### Operación (pre-piloto)

- [ ] Ejecutar `scripts/verify-supabase-production.sql` en remoto (15 migraciones incl. Fase 1.1 + `20260712120000_mvp_close_v1`).
- [ ] Smoke test manual C1–C7 (`NCOTO_TECH_STABILIZATION.md`).
- [ ] Ensayar demo con `DEMO_CREDENTIALS.md`.

### Fase 2+

Ver `PENDIENTES_FASE2.md` y `NCOTO_ROADMAP.md`.

---

*Última actualización: cierre MVP v1 — registro por código, emergencia Realtime, RPCs guardia, seed 2 cotos.*
