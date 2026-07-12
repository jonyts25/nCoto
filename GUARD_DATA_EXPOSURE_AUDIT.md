# NCoto — Auditoría de exposición de datos (rol `guard`)

**Fecha:** 2026-07-12  
**Alcance:** MVP v1 — caseta web y móvil  
**Principio:** el guardia solo necesita datos operativos para autorizar acceso, sin PII del residente.

---

## Resumen

| Capa | Antes | Después |
|------|-------|---------|
| Lista "hoy" | `SELECT *` en `visits` vía PostgREST | RPC `list_guard_todays_visits()` |
| Detalle pase escaneado | `SELECT *` en `visits` | RPC `get_guard_visit_for_security()` |
| Bitácora móvil | `SELECT *` todas las visitas del coto | RPC `list_guard_visit_log()` |
| RPC mora | `peek_visit_resident_is_delinquent` → boolean | Sin cambio (ya era sí/no) |
| RPC acceso | `peek_visit_access_action` → boolean `is_delinquent` | Sin cambio |
| Perfiles (`profiles`) | Guardia **no** puede SELECT otros perfiles (RLS) | Sin cambio |

---

## Tabla antes / después por RPC y vista

### `peek_visit_resident_is_delinquent(p_visit_id)`

| Campo | Antes | Después |
|-------|-------|---------|
| Retorno | `boolean` | `boolean` |
| Expone teléfono residente | No | No |
| Expone nombre residente | No | No |

### `peek_visit_exists_for_security(p_visit_id)`

| Campo | Antes | Después |
|-------|-------|---------|
| Retorno | `boolean` | `boolean` |

### `peek_visit_access_action(p_visit_id)`

| Campo | Antes | Después |
|-------|-------|---------|
| `action` | Sí | Sí |
| `usage_mode` | Sí | Sí |
| `presence` | Sí | Sí |
| `can_register` | Sí | Sí |
| `reason` | Sí (código operativo) | Sí |
| `is_delinquent` | Sí (boolean) | Sí (boolean, sin detalle de adeudo) |
| Nombre/teléfono residente | No | No |

### Lista "visitas previstas hoy" — web `listTodaysVisitsForGuard` / móvil `listGuardTodaysVisits`

| Campo | Antes (`visits.*`) | Después (RPC) |
|-------|-------------------|---------------|
| `id` | Sí | Sí (necesario para escaneo) |
| `guest_name` | Sí | Sí |
| `visit_type` | Sí | Sí (eventual/frecuente/servicio/paquetería) |
| `house_number` | **No** (faltaba) | **Sí** (vía join interno, sin perfil) |
| `valid_day` / ventana horaria | Sí | Sí |
| `usage_mode` / `presence` | Sí | Sí |
| `is_delinquent` | **No** en lista | **Sí** (boolean) |
| `resident_id` | Sí (UUID) | **No** |
| `note` / `plates` | Sí en fila cruda | No en lista (solo en detalle al escanear) |
| Teléfono / email residente | No (RLS profiles) | No |

**Tipos incluidos hoy:** eventual, frecuente, servicio, paquetería (filtro SQL + misma lógica de “hoy”).

### Detalle pase — `loadVisitForSecurityScreen` / `get_guard_visit_for_security`

| Campo | Antes | Después |
|-------|-------|---------|
| `guest_name` | Sí | Sí |
| `visit_type` | Sí | Sí |
| `house_number` | No | Sí |
| Horario / `valid_day` | Sí | Sí |
| `plates` / `note` | Sí (operativo caseta) | Sí |
| `schedule` (frecuente) | Sí | Sí |
| `is_delinquent` | Solo vía peek separado | Sí en payload RPC |
| `resident_id` | Sí | **No** |

### Bitácora móvil — `logs.tsx` / `list_guard_visit_log`

| Campo | Antes | Después |
|-------|-------|---------|
| `guest_name` | Sí | Sí |
| `visit_type` | Sí | Sí |
| `house_number` | No | Sí |
| `status` | Sí | Sí |
| `created_at` | Sí | Sí |
| `is_delinquent` | No | Sí (boolean) |
| Datos de perfil residente | No | No |

### Emergencias — `emergency_alerts` (nuevo MVP v1)

| Campo | Guardia ve | Residente ve |
|-------|------------|--------------|
| `house_number` | Sí | Propio alerta |
| Teléfono residente | **No** | N/A |
| Nombre residente | **No** | N/A |

---

## Datos explícitamente excluidos para guardia

- `profiles.phone`, `profiles.full_name`, `profiles.email` de otros usuarios
- `profiles.display_name` del titular del pase
- `resident_id` en respuestas RPC de listado/detalle
- Monto o detalle de mora (solo flag booleano)
- Cualquier dato de módulos Fase 2/3 (pagos, avisos, tesorería)

---

## Riesgo residual

1. Un guardia técnico podría llamar PostgREST `visits?select=*` directamente mientras RLS permita SELECT — mitigación futura: vista `guard_visits_safe` + revocar SELECT directo (fuera de alcance MVP v1).
2. `chat.tsx` (Fase 2) muestra `residentName` — tab oculta, no demo v1.

---

*Actualizar si se añaden nuevas pantallas de caseta.*
