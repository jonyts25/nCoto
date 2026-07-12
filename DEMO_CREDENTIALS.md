# NCoto — Credenciales y guión de demo

**Contraseña sugerida (solo entornos de prueba):** `DemoNCoto2026!`  
**Códigos de registro:** `DEMO-NCOTO-ALPHA` · `DEMO-NCOTO-BETA`

---

## Orden de setup

1. Aplicar migraciones en Supabase (`supabase db push` o SQL Editor en orden).
2. Ejecutar `supabase/seed-demo.sql` secciones A y B.
3. Crear usuarios en **Authentication → Users** (Auto Confirm ✅).
4. Ejecutar **`supabase/scripts/demo_assign_profiles_and_visits.sql`** (perfiles + visitas sección C).
5. Verificar con `scripts/verify-supabase-production.sql`.

---

## Usuarios demo (Auth 2026-07-12)

| Email | UUID | Rol | Coto | Casa |
|-------|------|-----|------|------|
| `alpha.residente1@ncoto.demo` | `fe20bf9d-f29e-402d-a54a-fdf3b7cc2bd3` | resident | Alpha | 10 |
| `alpha.residente2@ncoto.demo` | `928e9fce-a74e-4030-aea7-4dd6d3cf76e0` | resident | Alpha | 4 |
| `alpha.residente3@ncoto.demo` | `8ad9845f-1c53-4501-a878-9c6cbee84d36` | resident | Alpha | — (pending) |
| `alpha.guardia@ncoto.demo` | `b0bbf5ba-7469-4af2-847c-bd5c7c0b9516` | guard | Alpha | — |
| `alpha.admin@ncoto.demo` | `5bb5ef24-50c0-421e-876f-b7e3f098532c` | coto_admin | Alpha | — |
| `beta.residente1@ncoto.demo` | `132518a8-db55-4498-9a45-bf646b95b114` | resident | Beta | 2 |
| `beta.guardia@ncoto.demo` | `3b562e72-ec59-4141-960b-1fdf7e3c3ce8` | guard | Beta | — |
| `beta.admin@ncoto.demo` | `935e09b0-7408-4468-9080-a9ec1915425e` | coto_admin | Beta | — |

**Property IDs:** casa 10 `cccccccc-cccc-4ccc-8ccc-cccccccccc10` · casa 4 `2e9a3014-c32b-4674-8c1e-ae53dda37be4` · lote Beta 2 `2e790258-d0a4-4af9-9c9d-252cc5c01575`

Script listo (UUID reales + bypass trigger de rol + visitas):  
`supabase/scripts/demo_assign_profiles_and_visits.sql`

---

## Guión rápido (10 min)

1. **Residente Alpha** → Registrar visita → mostrar QR eventual.
2. **Caseta web** (`/guardia/scan`) con `alpha.guardia@ncoto.demo` → lista hoy incluye servicio/paquetería → simular escaneo.
3. **Admin Alpha** → marcar casa 10 en mora → residente no crea visitas → caseta bloquea ingreso.
4. **Multi-tenant:** login `beta.guardia@ncoto.demo` → solo ve visitas Beta.
5. **Emergencia:** residente long-press SOS → aparece en caseta web (Realtime) → confirmar atención.

---

## URLs

| Canal | URL / ruta |
|-------|------------|
| Caseta web | `/guardia/scan` |
| Admin morosidad web | `/admin/dashboard` |
| App móvil | Expo — mismo Supabase URL/anon key |
