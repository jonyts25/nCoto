#!/usr/bin/env bash
# Despliega push-notifications y documenta la config de ncoto_internal.push_edge_config.
# Requiere: supabase CLI enlazado (supabase link) y acceso al proyecto.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

echo "==> Desplegando Edge Function push-notifications..."
npx --yes supabase functions deploy push-notifications --no-verify-jwt

echo ""
echo "==> Configura el secreto en Supabase Dashboard → Edge Functions → Secrets:"
echo "    PUSH_NOTIFICATIONS_WEBHOOK_SECRET=<valor-seguro-compartido>"
echo ""
echo "==> Luego ejecuta en SQL Editor (reemplaza placeholders):"
cat <<'SQL'
INSERT INTO ncoto_internal.push_edge_config (id, function_url, anon_key, webhook_secret)
VALUES (
  1,
  'https://<PROJECT_REF>.supabase.co/functions/v1/push-notifications',
  '<SUPABASE_ANON_KEY>',
  '<MISMO_PUSH_NOTIFICATIONS_WEBHOOK_SECRET>'
)
ON CONFLICT (id) DO UPDATE SET
  function_url = EXCLUDED.function_url,
  anon_key = EXCLUDED.anon_key,
  webhook_secret = EXCLUDED.webhook_secret;
SQL

echo ""
echo "==> Prueba: aprueba un comprobante; el residente debe recibir push si tiene expo_push_token."
