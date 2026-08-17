#!/usr/bin/env bash
# Valoric B2B — cumulative gate suite
# Runs all gates in sequence. Exits non-zero on first failure.
set -euo pipefail
cd "$(dirname "$0")"

GATES=("deps" "compile" "format" "test")
FAILED=()

echo "═══════════════════════════════════════════════"
echo "  Valoric B2B — Gate Suite"
echo "═══════════════════════════════════════════════"

for gate in "${GATES[@]}"; do
  echo ""
  echo "─── GATE: $gate ───"
  case "$gate" in
    deps)
      mix deps.get || FAILED+=("deps")
      ;;
    compile)
      mix compile --warnings-as-errors || FAILED+=("compile")
      ;;
    format)
      mix format --check-formatted || FAILED+=("format")
      ;;
    test)
      mix test || FAILED+=("test")
      ;;
  esac
done

echo ""
echo "═══════════════════════════════════════════════"
if [ ${#FAILED[@]} -eq 0 ]; then
  echo "  ✅ ALL GATES PASSED"
else
  echo "  ❌ GATE FAILED: ${FAILED[*]}"
  exit 1
fi
echo "═══════════════════════════════════════════════"
