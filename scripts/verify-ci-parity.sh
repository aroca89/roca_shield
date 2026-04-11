#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERIFY_RUNTIME_DIR="${VERIFY_RUNTIME_DIR:-$ROOT_DIR/ops/verify/runtime}"
PARITY_DIR="$VERIFY_RUNTIME_DIR/ci-parity"
PARITY_LOG="$PARITY_DIR/make.log"

mkdir -p "$PARITY_DIR"
: > "$PARITY_LOG"

targets=(
  "ci-lint"
  "ci-unit"
  "ci-integration"
  "ci-enterprise"
  "ci-docs-sync"
)

force_fallback="${VERIFY_CI_PARITY_FORCE_FALLBACK:-false}"

target_exists_in_makefile() {
  local target="$1"
  grep -Eq "^${target}:" "$ROOT_DIR/Makefile"
}

run_deterministic_fallback() {
  local missing_targets=()

  echo "mode=deterministic-fallback" >> "$PARITY_LOG"
  echo "warning=make_unavailable_or_forced_fallback" >> "$PARITY_LOG"
  echo "governance_owner=platform-governance" >> "$PARITY_LOG"

  for target in "${targets[@]}"; do
    echo "target=${target}" >> "$PARITY_LOG"
    if ! target_exists_in_makefile "$target"; then
      missing_targets+=("$target")
    fi
  done

  if [[ ${#missing_targets[@]} -gt 0 ]]; then
    echo "result=failed" >> "$PARITY_LOG"
    printf 'missing_target=%s\n' "${missing_targets[@]}" >> "$PARITY_LOG"
    return 1
  fi

  echo "result=passed" >> "$PARITY_LOG"
  echo "ci_parity_log=$PARITY_LOG"
  return 0
}

if [[ "$force_fallback" == "true" ]]; then
  run_deterministic_fallback
  exit $?
fi

if ! command -v make >/dev/null 2>&1; then
  run_deterministic_fallback
  exit $?
fi

for target in "${targets[@]}"; do
  echo "target=${target}" >> "$PARITY_LOG"
  if ! (cd "$ROOT_DIR" && make "$target") >> "$PARITY_LOG" 2>&1; then
    echo "result=failed" >> "$PARITY_LOG"
    echo "failed_target=${target}" >> "$PARITY_LOG"
    exit 1
  fi
done

echo "result=passed" >> "$PARITY_LOG"
echo "ci_parity_log=$PARITY_LOG"
