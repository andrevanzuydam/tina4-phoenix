#!/usr/bin/env bash
# issue 9394 through a server, blobs written through the API (populate.py), gbak -b / -rep over TCP.
# Usage: repro-api.sh <client root> <port> <server dir>
set -u
R="${1:?client root}"; P="${2:?port}"; W="${3:?server dir}"; export FIREBIRD="$R" FB_ROOT="$R"; unset FIREBIRD_BOOT_BUILD
PY="${PY:-$HOME/projects/phoenix-qa-runs/venv/bin/python}"; H="$(cd "$(dirname "$0")" && pwd)"
GBAK=("$R/bin/gbak" -user SYSDBA -password masterkey)   # local test credentials
for spec in "1 70 950" "4 70 950" "1001 1 1"; do
  set -- $spec; tag="c$1"
  "$PY" "$H/populate.py" "localhost/$P:$W/api_src_$tag.fdb" $1 $2 $3
  bk=$(mktemp -d)/b.fbk
  "${GBAK[@]}" -b "localhost/$P:$W/api_src_$tag.fdb" "$bk"; echo "  backup rc=$?"
  out=$("${GBAK[@]}" -rep "$bk" "localhost/$P:$W/api_dst_$tag.fdb" 2>&1); echo "  restore rc=$? ${out:+[$(echo "$out" | tr '\n' ' ')]}"; rm -rf "$(dirname "$bk")"
done
