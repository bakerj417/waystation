#!/bin/sh
# Runs every local gate: luacheck, busted, LuaLS check, toc_lint, generated-file freshness, Python tests.
# Run from the repo root. In WSL, tools come from scripts/setup-wsl-tools.sh.
set -eu

[ -d "$HOME/.waystation-tools/bin" ] && PATH="$HOME/.waystation-tools/bin:$PATH"
[ -d "$HOME/.waystation-tools/bin" ] && eval "$("$HOME/.waystation-tools/bin/luarocks" --tree "$HOME/.waystation-tools" path)"
PY="${PYTHON:-python3}"

step() { printf '\n== %s\n' "$1"; }

step luacheck
luacheck . -q

step "busted + Domain coverage"
rm -f luacov.stats.out luacov.report.out
busted --coverage
luacov
"$PY" -I tools/coverage_gate.py luacov.report.out --min 90

step "toc_lint"
"$PY" -I tools/toc_lint.py Waystation.toc 16001

step "generated files up to date"
"$PY" -I tools/gen_required_api.py --check

step "python tests"
"$PY" -I -m unittest discover -s tools/tests -p 'test_*.py'
"$PY" -I -m unittest discover -s tools/etl/tests -p 'test_*.py'

step "lua-language-server --check"
[ -d .luals/wow-api/Annotations ] || sh scripts/fetch-wow-api.sh
LOG="$(mktemp -d)"
lua-language-server --check . --checklevel=Warning --logpath "$LOG" >"$LOG/out.txt" 2>&1 || true
if grep -q "problems found" "$LOG/out.txt" && ! grep -q "no problems found" "$LOG/out.txt"; then
  sed 's/\x0d/\n/g' "$LOG/out.txt" | grep -E 'Error|Warning|^    ' ; exit 1
fi
echo "LuaLS: no problems"

printf '\nAll checks passed.\n'
