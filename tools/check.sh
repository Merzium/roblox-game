#!/usr/bin/env bash
# One command for everything that can be verified without Studio. They run in parallel; about two minutes on four cores.
#   tools/check.sh [types|tests|build]   (default: all)
set -uo pipefail
cd "$(dirname "$0")/.."
LSP=${LUAU_LSP:-luau-lsp}
DEFS=${ROBLOX_DEFS:-/home/user/tools/luau-lsp/scripts/globalTypes.d.luau}
what=${1:-all}; tmp=$(mktemp -d); pids=(); names=()
run() { ("${@:2}" >"$tmp/$1.log" 2>&1) & pids+=($!); names+=("$1"); }
if [[ $what == all || $what == types ]]; then
  # type-check against the code only, so it works before the .rbxm assets are generated
  jq 'walk(if type == "object" then with_entries(select((.value | type) != "object" or ((.value["$path"] // "") | endswith(".rbxm") | not))) else . end)' default.project.json > types.project.json
  rojo sourcemap types.project.json -o sourcemap.json >/dev/null; rm -f types.project.json
  run types "$LSP" analyze --definitions="$DEFS" --sourcemap=sourcemap.json --no-strict-dm-types src
fi
if [[ $what == all || $what == tests ]]; then for t in tests/*.spec.luau tests/economy_sim.luau; do run "$(basename "$t" .luau)" lune run "$t"; done; fi
if [[ $what == all || $what == build ]]; then mkdir -p out; run build rojo build default.project.json -o out/GrowAndSteal.rbxl; fi
fail=0
for i in "${!pids[@]}"; do
  if wait "${pids[$i]}"; then echo "ok    ${names[$i]}  $(tail -n1 "$tmp/${names[$i]}.log")"; else fail=1; echo "FAIL  ${names[$i]}"; grep -v '^  ok' "$tmp/${names[$i]}.log" | tail -n 60; fi
done
rm -rf "$tmp"; exit $fail
