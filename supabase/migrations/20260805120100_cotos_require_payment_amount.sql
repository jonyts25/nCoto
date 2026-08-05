-- Permite que cada coto exija monto en comprobantes (default: sí).
-- Cuando require_payment_amount = true, el residente debe capturar monto > 0 antes de subir.

ALTER TABLE public.cotos
  ADD COLUMN IF NOT EXISTS require_payment_amount boolean NOT NULL DEFAULT true;

COMMENT ON COLUMN public.cotos.require_payment_amount IS
  'Si true, los residentes deben indicar un monto válido (> 0) al subir comprobantes de pago.';
