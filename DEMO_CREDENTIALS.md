# NCoto — Credenciales y guión de demo

**Contraseña sugerida (solo entornos de prueba):** `DemoNCoto2026!`  
**Códigos de registro:** `DEMO-NCOTO-ALPHA` · `DEMO-NCOTO-BETA`

---

## Orden de setup

1. Aplicar migraciones en Supabase (`supabase db push` o SQL Editor en orden).
2. Ejecutar `supabase/seed-demo.sql` secciones A y B.
3. Crear usuarios en **Authentication → Users** (Auto Confirm ✅).
4. Ejecutar los `UPDATE` de perfiles (sección abajo) con UUID reales de Auth.
5. Ejecutar sección C de `seed-demo.sql` (visitas).
6. Verificar con `scripts/verify-supabase-production.sql`.

---

## Usuarios demo

| Email | Rol | Coto | Código registro | Casa | Notas |
|-------|-----|------|-----------------|------|-------|
| `alpha.residente1@ncoto.demo` | resident | Alpha | DEMO-NCOTO-ALPHA | 10 | Owner, aprobado |
| `alpha.residente2@ncoto.demo` | resident | Alpha | DEMO-NCOTO-ALPHA | 4 | Tenant, aprobado |
| `alpha.residente3@ncoto.demo` | resident | Alpha | DEMO-NCOTO-ALPHA | — | Pending (onboarding demo) |
| `alpha.guardia@ncoto.demo` | guard | Alpha | — | — | Caseta web + móvil |
| `alpha.admin@ncoto.demo` | coto_admin | Alpha | — | — | Morosidad + directorio |
| `beta.residente1@ncoto.demo` | resident | Beta | DEMO-NCOTO-BETA | 2 | Aislamiento multi-tenant |
| `beta.guardia@ncoto.demo` | guard | Beta | — | — | Segundo coto |
| `beta.admin@ncoto.demo` | coto_admin | Beta | — | — | Segundo coto |

---

## UPDATE profiles (reemplazar `<UID_*>` y `<PROPERTY_ID_*>`)

Obtener property id:

```sql
SELECT id, house_number, coto_id FROM public.properties
WHERE coto_id = 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee'::uuid AND house_number IN ('10','4');
```

```sql
-- ALPHA residente 1 (casa 10)
UPDATE public.profiles SET
  coto_id = 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee'::uuid,
  role = 'resident', property_id = '<PROPERTY_ID_CASA_10>'::uuid,
  house_number = '10', display_name = 'Vecino Alpha 10', full_name = 'Vecino Alpha 10',
  approval_status = 'approved', occupancy_kind = 'owner',
  email = 'alpha.residente1@ncoto.demo'
WHERE id = '<UID_ALPHA_RES1>'::uuid;

-- ALPHA residente 2 (casa 4, tenant)
UPDATE public.profiles SET
  coto_id = 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee'::uuid,
  role = 'resident', property_id = '<PROPERTY_ID_CASA_4>'::uuid,
  house_number = '4', display_name = 'Inquilino Alpha 4', full_name = 'Inquilino Alpha 4',
  approval_status = 'approved', occupancy_kind = 'tenant',
  email = 'alpha.residente2@ncoto.demo'
WHERE id = '<UID_ALPHA_RES2>'::uuid;

-- ALPHA guardia + admin (sin property_id)
UPDATE public.profiles SET
  coto_id = 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee'::uuid,
  role = 'guard', display_name = 'Guardia Alpha', approval_status = 'approved',
  email = 'alpha.guardia@ncoto.demo'
WHERE id = '<UID_ALPHA_GUARD>'::uuid;

UPDATE public.profiles SET
  coto_id = 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee'::uuid,
  role = 'coto_admin', display_name = 'Admin Alpha', approval_status = 'approved',
  email = 'alpha.admin@ncoto.demo'
WHERE id = '<UID_ALPHA_ADMIN>'::uuid;

-- BETA (mismo patrón con coto bbbbbbbb-...)
```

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
