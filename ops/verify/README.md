# Verify artifact policy

## Path convention

- `ops/verify/runtime/**` → **generated at runtime** (CI/local evidence, non-trackable).
- `ops/verify/fixtures/**` → **deterministic fixtures** kept intentionally under version control.

## Runtime vs fixtures

1. Verification scripts MUST write generated artifacts to `ops/verify/runtime/**`.
2. Fixture snapshots MUST be explicit and deterministic under `ops/verify/fixtures/reports/**`.
3. Generated runtime files MUST NOT be committed outside fixtures.

## Refreshing fixtures (explicit only)

Use `VERIFY_REFRESH_FIXTURES=true` only when intentionally refreshing deterministic fixture snapshots.

```bash
VERIFY_REFRESH_FIXTURES=true bash scripts/verify-enterprise-fallback.sh
```

## CI breach rule

Any generated artifact committed outside `ops/verify/fixtures/**` is a policy breach and MUST fail CI.

Reference enforcement hook:

```bash
VERIFY_HYGIENE_STRICT=true bash scripts/verify-artifact-hygiene.sh
```
