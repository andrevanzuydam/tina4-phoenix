#!/usr/bin/env bash
# issues 9387 / 9388: list a two-database limbo transaction through the Services API and with gfix.
# Usage: repro.sh <engine root> <server port> <dir> <path-length: 0 = short paths, 128 = 9388>
# SYSDBA/masterkey: local test credentials.
set -u
R="${1:?root}"; P="${2:?port}"; DIR="${3:?dir}"; L="${4:-0}"; export FIREBIRD="$R"; unset FIREBIRD_BOOT_BUILD
H="$(cd "$(dirname "$0")" && pwd)"; PY="${PY:-$HOME/projects/phoenix-qa-runs/venv/bin/python}"
rm -rf "$DIR"; mkdir -p "$DIR"
out=$(FB_ROOT="$R" "$PY" "$H/limbo.py" "$DIR" "$L" 2>&1); echo "$out"
A=$(echo "$out" | awk 'NR==1{print $2}')
[[ -n "$A" ]] || exit 1
echo "-- fbsvcmgr rpr_list_limbo_trans (server on $P):"
"$R/bin/fbsvcmgr" "localhost/$P:service_mgr" -user SYSDBA -password masterkey action_repair dbname "$A" rpr_list_limbo_trans 2>&1; echo "   rc=$?"
pgrep -f "$R/bin/firebird" >/dev/null && echo "   server still running" || echo "   SERVER GONE"
echo "-- gfix -list (client side):"
ISC_USER=SYSDBA ISC_PASSWORD=masterkey "$R/bin/gfix" -list "$A" 2>&1; echo "   rc=$?"
