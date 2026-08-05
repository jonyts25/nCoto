# NCoto — Review de alineación repo vs documentación

**Fecha de verificación:** 2026-08-05  
**Repo canónico:** https://github.com/jonyts25/nCoto  
**Rama verificada:** `main` @ commit `2f6f645`  
**Verificado por:** Cursor Cloud Agent (vía `git log`, `gh pr list`, lectura de archivos en workspace)

---

## Veredicto ejecutivo

**El trabajo descrito en los documentos SÍ está aplicado en el código.** No es un caso de “documentación sin implementación”.

La confusión de Claude viene muy probablemente de:

1. **Repo con C mayúscula:** el remoto es `jonyts25/nCoto`, no `jonyts25/ncoto`. Los enlaces en `NCOTO_MODULOS_DESCONGELAMIENTO_FASES.md` apuntaban a `.../ncoto/pull/N` (minúsculas) — GitHub suele redirigir, pero herramientas/lectores pueden fallar o mostrar otro contexto.
2. **Vista desactualizada de PRs:** en GitHub hay **7 PRs mergeados** (#1–#7), no “2 PRs totales”. El #2 está **MERGED**, no abierto.
3. **Copia local sin `git pull`:** si Claude lee archivos locales viejos, verá `NCOTO_MVP_SCOPE.md` anterior a PR #7.

**Acción recomendada para Claude:** `git fetch origin && git checkout main && git pull origin main` en el clone de `jonyts25/nCoto`.

---

## Pull Requests — estado real en GitHub

| PR | Título | Estado | Mergeado | URL |
|----|--------|--------|----------|-----|
| #1 | docs: análisis detallado de estado del proyecto NCoto | MERGED | 2026-07-12 | https://github.com/jonyts25/nCoto/pull/1 |
| #2 | feat(mvp-v1): cierre MVP para demo/piloto | MERGED | 2026-07-12 | https://github.com/jonyts25/nCoto/pull/2 |
| #3 | docs: auditoría técnica de módulos congelados | MERGED | 2026-08-05 | https://github.com/jonyts25/nCoto/pull/3 |
| #4 | fix(rls): scope payment-proofs admin Storage reads to effective coto | MERGED | 2026-08-05 | https://github.com/jonyts25/nCoto/pull/4 |
| #5 | feat(board): treasury navigation + board_member visits investigation | MERGED | 2026-08-05 | https://github.com/jonyts25/nCoto/pull/5 |
| #6 | docs: tracker de fases de descongelamiento de módulos | MERGED | 2026-08-05 | https://github.com/jonyts25/nCoto/pull/6 |
| #7 | sync scope + Avisos Fase 1 (UPDATE/DELETE RLS) | MERGED | 2026-08-05 | https://github.com/jonyts25/nCoto/pull/7 |

**Commits de merge en `main` (extracto):**

```
2f6f645 docs: mark announcements Fase 1 migration applied in remote Supabase
bc48c14 Merge pull request #7
1994f5c Merge pull request #6
478f62c Merge pull request #5
696f9fd Merge pull request #4
3b7de25 Merge pull request #3
d0c3c0e Merge pull request #2
```

---

## Checklist: ¿existe el código que dicen los docs?

### Comprobantes de pago (PR #4)

| Artefacto | ¿Existe en `main`? | Ruta |
|-----------|-------------------|------|
| Migración RLS Storage cross-tenant fix | ✅ | `supabase/migrations/20260805120000_payment_proofs_storage_admin_coto_scope.sql` |
| Migración `require_payment_amount` | ✅ | `supabase/migrations/20260805120100_cotos_require_payment_amount.sql` |
| Tab Pagos residente visible | ✅ | `mobile/app/(resident)/_layout.tsx` — tab `payments` sin `href: null` |
| Tab Pagos admin visible | ✅ | `mobile/app/(admin)/_layout.tsx` — tab `pending_payments` |
| Validación monto en cliente | ✅ | `mobile/src/features/cotos/repo.ts`, `mobile/src/features/payments/repo.ts` |
| Historial + export web | ✅ | `web/components/admin/PendingPaymentsSection.tsx`, `web/lib/admin/paymentsExport.ts` |

### Mesa directiva + Tesorería (PR #5)

| Artefacto | ¿Existe en `main`? | Ruta |
|-----------|-------------------|------|
| Tab Tesorería para board/admin/coto_admin | ✅ | `mobile/app/(resident)/_layout.tsx` — `canAccessTreasury()` |
| Enlace perfil → tesorería | ✅ | `mobile/app/(resident)/profile.tsx` |
| Web tesorería ampliada | ✅ | `web/components/board/BoardTreasuryClient.tsx` |

### Avisos Fase 1 (PR #7)

| Artefacto | ¿Existe en `main`? | Ruta |
|-----------|-------------------|------|
| Políticas UPDATE/DELETE announcements | ✅ | `supabase/migrations/20260805130000_announcements_update_delete_policies.sql` |
| Aplicada en Supabase remoto | ✅ (usuario confirmó) | Nota en `NCOTO_MODULOS_DESCONGELAMIENTO_FASES.md` |

### Documentación

| Documento | Estado en `main` |
|-----------|------------------|
| `NCOTO_MODULOS_CONGELADOS_AUDIT.md` | ✅ PR #3 |
| `NCOTO_MODULOS_DESCONGELAMIENTO_FASES.md` | ✅ PR #6 + updates #7 |
| `NCOTO_MVP_SCOPE.md` | ✅ Sincronizado en PR #7 |

---

## NCOTO_MVP_SCOPE.md — respuesta a la duda de Claude

**Pregunta:** ¿Sigue diciendo "NO MVP" para Comprobantes y Mesa/Tesorería?

**Respuesta en `main` actual:** **NO.** Ya están en "Qué incluye el MVP v1":

- Residente: `Subir comprobantes de pago` → ✅ Descongelado 2026-08-05  
- Residente: `Tesorería (mesa directiva)` → ✅ Descongelado 2026-08-05  
- Admin: `Validación de comprobantes de pago` → ✅ Descongelado 2026-08-05  
- Admin: `Tesorería del coto` → ✅ Descongelado 2026-08-05  

En **"Qué NO incluye"** ya **no** aparecen Comprobantes ni Mesa/Tesorería. Siguen congelados:

- Avisos / announcements  
- Finanzas avanzadas (reconciliación, ledger por unidad, etc.)

**Push comprobante:** documentado como ⏸ pendiente ops — no prometer a cliente hasta configurar `ncoto_internal.push_edge_config`.

Si Claude aún ve "Roadmap futuro — NO MVP" para comprobantes/tesorería, está leyendo una **versión anterior** a PR #7.

---

## Bug de documentación encontrado (corregido)

En `NCOTO_MODULOS_DESCONGELAMIENTO_FASES.md`, los enlaces a PR #3–#5 usaban:

- ❌ `https://github.com/jonyts25/ncoto/pull/N` (minúsculas)

Deben ser:

- ✅ `https://github.com/jonyts25/nCoto/pull/N` (C mayúscula, nombre real del repo)

Corrección incluida en el mismo commit que publica este review.

---

## Pendientes reales (no son discrepancias)

| Item | Estado |
|------|--------|
| Push comprobantes + avisos (config BD + deploy Edge Function) | ⏸ Ops pendiente |
| Avisos Fase 2 (muro residente, CRUD UI, tab visible) | ⏸ No iniciado |
| Avisos descongelado comercialmente en scope | ⏸ Hasta Fase 2 |

---

## Comandos de verificación (30 segundos)

Ejecutar en un clone local de `jonyts25/nCoto`:

```bash
git fetch origin
git checkout main
git pull origin main
git log --oneline -10
ls supabase/migrations/20260805120000_payment_proofs_storage_admin_coto_scope.sql
grep -n "Descongelado 2026-08-05" NCOTO_MVP_SCOPE.md
gh pr list --state all --limit 10
```

Resultado esperado:

- Migración `20260805120000_...` existe  
- `NCOTO_MVP_SCOPE.md` contiene "Descongelado 2026-08-05" en comprobantes/tesorería  
- `gh pr list` muestra PRs #1–#7, todos MERGED  

---

## Conclusión para Claude

| Hipótesis del mensaje anterior | Veredicto |
|--------------------------------|-----------|
| (1) Commits directos a main sin PR real | **Incorrecto** — PRs #3–#7 existen y están mergeados |
| (2) Documentación describe trabajo no aplicado | **Incorrecto** — migraciones, layouts y scope están en `main` |
| Scope no sincronizado | **Incorrecto en `main`** — sincronizado en PR #7; posible cache/local viejo |
| Solo 2 PRs en el repo | **Incorrecto** — hay 7 PRs mergeados |

**Base confiable para seguir con Avisos Fase 2** — Fase 1 (RLS UPDATE/DELETE) ya está en código y migración aplicada en remoto.

---

*Generado para compartir con Claude u otros revisores. Actualizar si cambia `main`.*
