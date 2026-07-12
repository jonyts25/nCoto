# Aplicar migración MVP close en Supabase remoto

El error `column "registration_code" does not exist` significa que **`20260712120000_mvp_close_v1.sql` no está aplicada** en tu proyecto remoto.

## Opción A — Supabase CLI (recomendado)

```bash
cd /ruta/al/repo
supabase link --project-ref TU_PROJECT_REF
supabase db push
```

Verifica que aparezca `20260712120000` en el listado.

## Opción B — SQL Editor (Dashboard)

1. Abre `supabase/migrations/20260712120000_mvp_close_v1.sql` en el repo.
2. Copia **todo** el contenido.
3. Supabase Dashboard → **SQL Editor** → New query → Pegar → **Run**.

Si Fase 1.1 tampoco está aplicada, aplica primero:
`supabase/migrations/20260616180000_visit_usage_mode_access_cycles.sql`

## Después de aplicar

1. Vuelve a correr `scripts/verify-supabase-production.sql` (bloque 0 primero).
2. `registration_code_column_exists` debe ser `true`.
3. `mvp_close_v1_applied` debe ser `true` (si usaste CLI; si pegaste SQL manual, registra la migración o usa solo el check de columna).
4. Opcional: descomenta el SELECT 3b en el script para ver códigos de registro.
5. Ejecuta secciones A–B de `supabase/seed-demo.sql` y sigue `DEMO_CREDENTIALS.md`.

## Códigos que crea la migración

| Coto | Código |
|------|--------|
| Default `00000000-...` | `NCOTO-DEFAULT-2026` |
| Demo Alpha (tras seed) | `DEMO-NCOTO-ALPHA` |
| Demo Beta (tras seed) | `DEMO-NCOTO-BETA` |
