# NCoto — Pendientes Fase 2 / Fase 3 (no tocar en MVP v1)

Items detectados durante el cierre MVP v1 que **no** se implementaron por regla de scope.

**Avance por módulo descongelado:** ver `NCOTO_MODULOS_DESCONGELAMIENTO_FASES.md`.

---

## Fase 2

| Item | Motivo / nota |
|------|----------------|
| Push notifications end-to-end | Edge `push-notifications` sin deploy; triggers en BD listos |
| WhatsApp proxy + `chat.tsx` | Fetch a bot comentado; webhook Meta incompleto (`bot/src/webhook.ts`) |
| Bot: degradar mensajes si unidad en mora | `PROJECT_STATUS.md` backlog |
| Meta Cloud API parser inbound | TODO en `webhook.ts` |
| Revocar SELECT directo `visits` para rol guard | Riesgo residual documentado en `GUARD_DATA_EXPOSURE_AUDIT.md` |
| Paridad completa lista hoy vs bitácora | Mejoras UX post-piloto |
| Catálogo proveedores editable por admin | Listas fijas en `visits.tsx` |

## Fase 3

| Item | Motivo / nota |
|------|----------------|
| Comprobantes de pago / `pending_payments` | Descongelado 2026-08-05 — ver NCOTO_MVP_SCOPE.md |
| Tesorería / `board_member` | Descongelado 2026-08-05 — tab Tesorería visible |
| `announcements` | Descongelado 2026-08-05 — ver NCOTO_MVP_SCOPE.md |
| Módulo `deliveries` UI | Solo BD |
| Partner Admin multi-coto | Diseño en `ROLES_AND_PERMISSIONS.md` |
| CI/CD pipeline | No bloquea demo |

## Operación

| Item | Nota |
|------|------|
| **Push comprobantes — config real en BD** | ⏸ Pendiente: `ncoto_internal.push_edge_config` tiene placeholders (`TU_PROJECT_REF`, etc.). Corregir con UPDATE + probar en dispositivo. Ver scripts/setup-push-notifications.sh |
| E2E automatizado (Detox/Playwright) | Smoke manual C1–C7 pendiente confirmación en dispositivo real |
| Verificación Supabase remota | Ejecutar `scripts/verify-supabase-production.sql` en proyecto enlazado |

---

*No modificar este archivo para registrar bugs de MVP v1 — usar issues o `PROJECT_STATUS.md`.*
