#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MANIFEST="$ROOT_DIR/ops/ci/required-checks.json"
CONTRIBUTING="$ROOT_DIR/CONTRIBUTING.md"
PR_TEMPLATE="$ROOT_DIR/.github/PULL_REQUEST_TEMPLATE.md"
WORKFLOW="$ROOT_DIR/.github/workflows/ci.yml"
MAKEFILE="$ROOT_DIR/Makefile"
VERIFY_RUNTIME_DIR="${VERIFY_RUNTIME_DIR:-$ROOT_DIR/ops/verify/runtime}"
PARITY_DIR="$VERIFY_RUNTIME_DIR/docs-sync"
PARITY_FILE="$PARITY_DIR/parity.json"
FORCE_FALLBACK="${VERIFY_DOCS_SYNC_FORCE_FALLBACK:-false}"

mkdir -p "$PARITY_DIR"

json_escape() {
  local value="$1"
  value="${value//\\/\\\\}"
  value="${value//\"/\\\"}"
  value="${value//$'\n'/ }"
  printf '%s' "$value"
}

json_array_from_lines() {
  local first=true
  local line
  printf '['
  while IFS= read -r line; do
    [[ -z "$line" ]] && continue
    if [[ "$first" == true ]]; then
      first=false
    else
      printf ','
    fi
    printf '"%s"' "$(json_escape "$line")"
  done
  printf ']'
}

write_parity_payload() {
  local status="$1"
  local mode="$2"
  local warning="$3"
  local required_count="$4"
  local missing_lines="$5"
  local extra_lines="$6"

  cat > "$PARITY_FILE" <<EOF
{
  "status": "$status",
  "mode": "$mode",
  "warning": "$warning",
  "required_check_count": $required_count,
  "missing": $(json_array_from_lines <<< "$missing_lines"),
  "extra": $(json_array_from_lines <<< "$extra_lines")
}
EOF
}

run_bash_fallback() {
  local checks=()
  local current_id=""
  local current_ci=""
  local current_target=""

  while IFS= read -r line; do
    case "$line" in
      *'"id"'*)
        current_id="${line#*: }"
        current_id="${current_id//\"/}"
        current_id="${current_id//,/}"
        current_id="${current_id// /}"
        ;;
      *'"ci_job"'*)
        current_ci="${line#*: }"
        current_ci="${current_ci//\"/}"
        current_ci="${current_ci//,/}"
        current_ci="${current_ci## }"
        ;;
      *'"local_target"'*)
        current_target="${line#*: }"
        current_target="${current_target//\"/}"
        current_target="${current_target//,/}"
        current_target="${current_target// /}"
        if [[ -n "$current_id" && -n "$current_ci" && -n "$current_target" ]]; then
          checks+=("$current_id|$current_ci|$current_target")
        fi
        current_id=""
        current_ci=""
        current_target=""
        ;;
    esac
  done < "$MANIFEST"

  local expected_lines=()
  local missing=()
  local extra=()
  local tuple=""
  local id=""
  local ci_job=""
  local local_target=""
  local expected_line=""

  for tuple in "${checks[@]}"; do
    IFS='|' read -r id ci_job local_target <<< "$tuple"
    expected_line="- \`$id\` | CI: \`$ci_job\` | Local: \`make $local_target\`"
    expected_lines+=("$expected_line")

    if ! grep -Fq -- "$expected_line" "$CONTRIBUTING"; then
      missing+=("CONTRIBUTING missing: $expected_line")
    fi
    if ! grep -Fq -- "$expected_line" "$PR_TEMPLATE"; then
      missing+=("PR template missing: $expected_line")
    fi
    if ! grep -Fq -- "name: $ci_job" "$WORKFLOW"; then
      missing+=("Workflow job name missing: $ci_job")
    fi
    if ! grep -Eq "^${local_target}:" "$MAKEFILE"; then
      missing+=("Make target missing: $local_target")
    fi
  done

  while IFS= read -r line; do
    [[ -z "$line" ]] && continue
    found="false"
    for expected_line in "${expected_lines[@]}"; do
      if [[ "$line" == "$expected_line" ]]; then
        found="true"
        break
      fi
    done
    if [[ "$found" != "true" ]]; then
      extra+=("CONTRIBUTING extra undocumented check: $line")
    fi
  done < <(grep -E "^- \`[^\`]+\` \| CI: \`[^\`]+\` \| Local: \`make [^\`]+\`" "$CONTRIBUTING" || true)

  while IFS= read -r line; do
    [[ -z "$line" ]] && continue
    found="false"
    for expected_line in "${expected_lines[@]}"; do
      if [[ "$line" == "$expected_line" ]]; then
        found="true"
        break
      fi
    done
    if [[ "$found" != "true" ]]; then
      extra+=("PR template extra undocumented check: $line")
    fi
  done < <(grep -E "^- \`[^\`]+\` \| CI: \`[^\`]+\` \| Local: \`make [^\`]+\`" "$PR_TEMPLATE" || true)

  local missing_blob=""
  local extra_blob=""

  if [[ ${#missing[@]} -gt 0 ]]; then
    missing_blob="$(printf '%s\n' "${missing[@]}")"
  fi
  if [[ ${#extra[@]} -gt 0 ]]; then
    extra_blob="$(printf '%s\n' "${extra[@]}")"
  fi

  local status="fallback-ok"
  if [[ ${#missing[@]} -gt 0 || ${#extra[@]} -gt 0 ]]; then
    status="drift"
  fi

  write_parity_payload "$status" "deterministic-fallback" "python3_unavailable_or_forced_fallback" "${#checks[@]}" "$missing_blob" "$extra_blob"

  if [[ "$status" == "drift" ]]; then
    echo "docs_ci_sync=drift"
    exit 1
  fi

  echo "docs_ci_sync=fallback-ok"
  return 0
}

if [[ ! -f "$MANIFEST" ]]; then
  write_parity_payload "drift" "error" "missing_manifest" 0 "missing_manifest:$MANIFEST" ""
  echo "missing_manifest=$MANIFEST"
  exit 1
fi

if [[ "$FORCE_FALLBACK" == "true" ]]; then
  run_bash_fallback
  exit $?
fi

if ! command -v python3 >/dev/null 2>&1; then
  run_bash_fallback
  exit $?
fi

if python3 - "$MANIFEST" "$CONTRIBUTING" "$PR_TEMPLATE" "$WORKFLOW" "$MAKEFILE" "$PARITY_FILE" <<'PY'
import json
import re
import sys
from pathlib import Path

manifest = Path(sys.argv[1])
contributing = Path(sys.argv[2])
pr_template = Path(sys.argv[3])
workflow = Path(sys.argv[4])
makefile = Path(sys.argv[5])
parity_file = Path(sys.argv[6])

checks = json.loads(manifest.read_text(encoding="utf-8"))["required_checks"]
contrib_text = contributing.read_text(encoding="utf-8")
pr_text = pr_template.read_text(encoding="utf-8")
workflow_text = workflow.read_text(encoding="utf-8")
make_text = makefile.read_text(encoding="utf-8")

missing = []

for c in checks:
    expected_line = f"- `{c['id']}` | CI: `{c['ci_job']}` | Local: `make {c['local_target']}`"

    if expected_line not in contrib_text:
        missing.append(f"CONTRIBUTING missing: {expected_line}")
    if expected_line not in pr_text:
        missing.append(f"PR template missing: {expected_line}")

    if f"name: {c['ci_job']}" not in workflow_text:
        missing.append(f"Workflow job name missing: {c['ci_job']}")

    if not re.search(rf"(?m)^{re.escape(c['local_target'])}:", make_text):
        missing.append(f"Make target missing: {c['local_target']}")

doc_lines = re.findall(r"- `[^`]+` \| CI: `[^`]+` \| Local: `make [^`]+`", contrib_text)
pr_lines = re.findall(r"- `[^`]+` \| CI: `[^`]+` \| Local: `make [^`]+`", pr_text)
expected = {
    f"- `{c['id']}` | CI: `{c['ci_job']}` | Local: `make {c['local_target']}`"
    for c in checks
}

extra_docs = sorted(set(doc_lines) - expected)
extra_pr = sorted(set(pr_lines) - expected)

if extra_docs:
    missing.extend([f"CONTRIBUTING extra undocumented check: {line}" for line in extra_docs])
if extra_pr:
    missing.extend([f"PR template extra undocumented check: {line}" for line in extra_pr])

payload = {
    "status": "ok" if not missing else "drift",
    "required_check_count": len(checks),
    "missing": sorted(missing),
    "extra": sorted(extra_docs + extra_pr),
}
parity_file.write_text(json.dumps(payload, indent=2, sort_keys=True) + "\n", encoding="utf-8")

if missing:
    print("docs_ci_sync=drift")
    for item in missing:
      print(f"- {item}")
    sys.exit(1)

print("docs_ci_sync=ok")
PY
then
  exit 0
fi

run_bash_fallback
