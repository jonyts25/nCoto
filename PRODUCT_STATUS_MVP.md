# NCoto — Estado producto MVP (solo lo implementado en código)

Auditoría **Lead PM + QA**: únicamente comportamiento y archivos **existentes** en el repositorio. No incluye roadmap, SLA comercial ni funciones solo documentadas fuera del código.

**Nota de modelo de datos:** la morosidad en base de datos es el booleano **`public.properties.is_delinquent`**. No aparece en el código analizado un campo `property_status = 'moroso'`; cualquier referencia a “moroso” en producto corresponde a **`is_delinquent === true`**.

---

## Módulo 1: Visitas y accesos (mobile residente / guardia + web caseta)

### Generación de QR y tipos de visita

| Feature | Cómo funciona hoy (lógica) | Ruta del código (archivo) | Estado |
|--------|----------------------------|---------------------------|--------|
| Tipos de visita | Enum en payload y formulario: `eventual`, `frecuente`, `servicio`, `paqueteria`. El QR v2 incluye `visitType` y `validDay` opcional. | `mobile/src/features/visits/types.ts`, `mobile/src/features/visits/qr.ts`, `mobile/app/(resident)/visits.tsx` | 100% funcional |
| Codificación QR | JSON del payload → `JSON.stringify` → Base64 (`encode` de `base-64`). Validación con Zod (v1 y v2). | `mobile/src/features/visits/qr.ts` | 100% funcional |
| Proveedores de servicio (lista fija) | Chips desde arreglo constante: Telmex, Total Play, Megacable, CFE, Agua, **Otro**. Si elige “Otro”, texto libre en `customServicio` y se usa como nombre de visitante. | `mobile/app/(resident)/visits.tsx` (`SERVICIO_OPTIONS`) | 100% funcional |
| Paquetería (lista fija) | Igual patrón: Amazon, Mercado Libre, FedEx, Estafeta, DHL, **Otro** + texto libre si aplica. | `mobile/app/(resident)/visits.tsx` (`PAQUET_OPTIONS`) | 100% funcional |
| Catálogo editable por admin | No hay tabla ni API para “proveedores del coto”; las listas son **constantes en código**. El admin **no** puede añadir nombres desde la app para que salgan como chips nuevos. | — | No implementado |
| Alerta al admin por uso repetido de “Otro” | No hay conteo, analytics ni notificación cuando un texto libre se repite. | — | No implementado |
| Vigencia / día del pase | Eventual / servicio / paquetería: día `validDay` y fin de vigencia local vía `endOfLocalDay`. Frecuente: `schedule` semanal, `valid_until` a ~1 año. | `mobile/src/features/visits/repo.ts`, `mobile/src/features/visits/validation.ts` | 100% funcional |

### Flujo guardia al escanear

| Feature | Cómo funciona hoy (lógica) | Ruta del código (archivo) | Estado |
|--------|----------------------------|---------------------------|--------|
| Guardia mobile: escaneo | Cámara `CameraView`, al leer QR decodifica payload y navega a `/(security)/{visitId}`. | `mobile/app/(security)/index.tsx`, `mobile/src/features/visits/qr.ts` | 100% funcional |
| Guardia mobile: carga pase | RPC `get_guard_visit_for_security` (sin `resident_id`) + `peek_visit_access_action`; mora antes de confirmar; casa en UI. | `mobile/src/features/visits/repo.ts`, `mobile/app/(security)/[id].tsx` | 100% funcional |
| Validación fecha/hora | **Eventual / servicio / paquetería:** `validDay` debe ser **hoy** (ISO local). **Frecuente:** día/horario en `schedule`. | `mobile/src/features/visits/validation.ts` | 100% funcional |
| Confirmar ingreso (mobile) | `register_visit_access` vía `peek_visit_access_action`; bloqueo mora coherente con web. | `mobile/app/(security)/[id].tsx` | 100% funcional |
| Guardia web: escaneo | HID + `peek_visit_access_action` + `register_visit_access`; mora; placas; alertas emergencia Realtime. | `web/components/guardia/GuardScanClient.tsx` | 100% funcional |
| Morosidad en caseta mobile vs web | Paridad vía `peek_visit_access_action` (ambos canales). | `web/` + `mobile/(security)/` | 100% funcional |

### Lista “esperados hoy” / cotejo por casa / avisos a residentes

| Feature | Cómo funciona hoy (lógica) | Ruta del código (archivo) | Estado |
|--------|----------------------------|---------------------------|--------|
| Lista del día (web caseta) | RPC `list_guard_todays_visits`: eventual, frecuente, servicio, paquetería; muestra casa y flag mora (sin datos de perfil residente). | `web/components/guardia/GuardScanClient.tsx`, `GUARD_DATA_EXPOSURE_AUDIT.md` | 100% funcional |
| Lista del día (móvil guardia) | Misma RPC en `(security)/index.tsx` bajo el escáner. | `mobile/app/(security)/index.tsx` | 100% funcional |
| Dashboard equivalente en app guardia | Bitácora vía `list_guard_visit_log` (campos mínimos). | `mobile/app/(security)/logs.tsx` | 100% funcional |

---

## Módulo 2: Administración y morosidad (mobile admin / web)

| Feature | Cómo funciona hoy (lógica) | Ruta del código (archivo) | Estado |
|--------|----------------------------|---------------------------|--------|
| Flag de morosidad | Persistencia en **`properties.is_delinquent`** (boolean). RPC `current_user_property_is_delinquent()` lee join perfil → propiedad. | `supabase/migrations/20260420120000_properties_backfill_and_delinquency_rls.sql` | 100% funcional (capa datos) |
| Toggle / botón moroso en UI admin | Panel `(admin)/index` + web `/admin/dashboard` con toggle por casa y Realtime. | `mobile/app/(admin)/index.tsx`, `web/components/admin/CotoPropertiesDashboard.tsx` | 100% funcional |
| Bloqueo crear visitas (residente) | RLS `INSERT` en `visits` exige `NOT current_user_property_is_delinquent()`. | `supabase/migrations/20260420120000_properties_backfill_and_delinquency_rls.sql` | 100% funcional |
| UI residente: restricción | Home: botón Generar visita deshabilitado + banner; pestaña Visitas redirige a home si moroso; formulario visitas con banner y campos deshabilitados. | `mobile/app/(resident)/index.tsx`, `mobile/app/(resident)/visits.tsx` | 100% funcional |
| Actualización en vivo | Suscripción Realtime a `UPDATE` de `properties` filtrado por `id` de la propiedad del usuario. | `mobile/app/(resident)/index.tsx` | 100% funcional (si Realtime está publicado en el proyecto) |
| Caseta web: bloqueo moroso | RPC `peek_visit_resident_is_delinquent` antes de permitir confirmar ingreso. | `web/components/guardia/GuardScanClient.tsx`, `web/lib/visits/securityRepo.ts` | 100% funcional |
| Emergencia residente | Long-press SOS → RPC `report_emergency()` → caseta web ve alerta Realtime (casa, sin teléfono). | `mobile/app/(resident)/index.tsx`, `emergency_alerts`, `GuardScanClient` | 100% funcional MVP |

---

## Módulo 3: Finanzas y reconciliación

| Feature | Cómo funciona hoy (lógica) | Ruta del código (archivo) | Estado |
|--------|----------------------------|---------------------------|--------|
| Carga de comprobantes por residente | No hay pantallas, tablas dedicadas ni endpoints en el árbol de app (`mobile/`, `web/`) bajo búsquedas por términos comprobante / upload / pago / reconciliación. | — | No implementado |
| Reconciliación de pagos | No implementado en código revisado. | — | No implementado |
| Lectura de correos / notificaciones bancarias | No hay workers, webhooks ni integraciones en este repo para ingerir depósitos desde email o push bancario. | — | No implementado |

*(Fuera de alcance de “solo código”: en un diseño posterior se podrían valorar webhooks del banco, SFTP, Open Banking, o bandeja de correo vía Edge Function + parser; hoy **no** hay base en el repositorio.)*

---

## Módulo 4: Super Admin y alcance multi-coto

| Feature | Cómo funciona hoy (lógica) | Ruta del código (archivo) | Estado |
|--------|----------------------------|---------------------------|--------|
| Selector de coto activo | Solo rol **`admin`** (superadmin en UI): `SuperCotoSelector` lista `cotos` y hace `UPDATE profiles SET active_coto_id = …` del usuario actual; `refetchProfile` y `scopeVersion` refrescan datos dependientes del tenant. | `mobile/src/features/profiles/SuperCotoSelector.tsx`, `mobile/src/context/CotoScopeContext.tsx`, `mobile/src/features/auth/useAuth.ts` | 100% funcional |
| Tenant efectivo en BD | `current_user_coto_id()` devuelve `COALESCE(active_coto_id, coto_id)` solo si `role = admin`; en caso contrario usa `coto_id` fijo. Las políticas RLS que usan esta función **cambian de alcance** al cambiar `active_coto_id`; no “mezclan” filas de dos cotos en una misma query: el contexto de lectura/escritura es el **coto efectivo actual**. | `supabase/migrations/20260419120000_superadmin_coto_scope_and_coto_admin.sql` | 100% funcional |
| Guardia y `active_coto_id` | RPC `peek_visit_exists_for_security` / mora caseta usan **`coto_id` físico** del perfil del guardia, no el coto activo del superadmin (comportamiento intencional en migración). | `supabase/migrations/20260419120000_superadmin_coto_scope_and_coto_admin.sql` | 100% funcional |
| “Partner Admin” / admin de admins | **No existe** el rol ni tablas de socio multi-coto en el enum `user_role` ni en pantallas. Solo `admin` y `coto_admin` además de `resident` y `guard`. | `mobile/src/features/visits/types.ts`, migraciones `user_role` | No implementado |
| Pestaña Avisos (admin) | `announcements.tsx` existe; tab oculta (`href: null`) — Fase 2 comercial. | `mobile/app/(admin)/announcements.tsx` | Implementado, fuera demo v1 |
| Panel / directorio admin | Morosidad + directorio aprobación operativos. | `mobile/app/(admin)/index.tsx`, `directory.tsx` | 100% funcional |

---

## Resumen QA rápido

- **Paridad caseta:** web y móvil usan `peek_visit_access_action` + RPCs guardia con datos mínimos (`GUARD_DATA_EXPOSURE_AUDIT.md`).
- **Registro:** código de coto obligatorio (`registration_code`), no UUID fijo.
- **Finanzas:** módulos en código; congelados comercialmente (Fase 3).

---

*Documento generado por auditoría estática del repositorio. Validar siempre contra el proyecto Supabase desplegado (migraciones aplicadas, Realtime, Edge Functions).*
