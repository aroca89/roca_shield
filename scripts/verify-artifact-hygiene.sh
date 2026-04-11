#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERIFY_RUNTIME_DIR="${VERIFY_RUNTIME_DIR:-$ROOT_DIR/ops/verify/runtime}"
HYGIENE_DIR="$VERIFY_RUNTIME_DIR/hygiene"
VIOLATIONS_FILE="$HYGIENE_DIR/violations.txt"
VERIFY_HYGIENE_STRICT="${VERIFY_HYGIENE_STRICT:-false}"

mkdir -p "$HYGIENE_DIR"

violations=()

while IFS= read -r tracked; do
  [[ -z "$tracked" ]] && continue
  case "$tracked" in
    ops/verify/README.md|ops/verify/fixtures/*|ops/verify/reports/*)
      ;;
    *)
      violations+=("$tracked")
      ;;
  esac
done < <(cd "$ROOT_DIR" && git ls-files ops/verify 2>/dev/null || true)

while IFS= read -r tracked; do
  [[ -z "$tracked" ]] && continue
  violations+=("$tracked")
done < <(cd "$ROOT_DIR" && git ls-files "overlay/audit/*.jsonl" 2>/dev/null || true)

if [[ ${#violations[@]} -eq 0 ]]; then
  : > "$VIOLATIONS_FILE"
  echo "hygiene=clean"
  echo "hygiene_violations=$VIOLATIONS_FILE"
  exit 0
fi

printf '%s\n' "${violations[@]}" | LC_ALL=C sort > "$VIOLATIONS_FILE"

echo "hygiene=violations"
echo "hygiene_violations=$VIOLATIONS_FILE"

if [[ "$VERIFY_HYGIENE_STRICT" == "true" ]]; then
  exit 1
fi
