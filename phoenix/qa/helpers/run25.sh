#!/usr/bin/env bash
# run25.sh <script.sql> [ss|sc] - run an isql script on 2.5.9 (jacobalberty image), server mode, fresh db (charset NONE unless CS set)
set -euo pipefail
SQL="$1"; MODE="${2:-ss}"; NAME="w2fb25$MODE$$"
docker run -d --platform linux/amd64 --name "$NAME" -e ISC_PASSWORD=masterkey "jacobalberty/firebird:2.5.9-$MODE" >/dev/null
trap 'docker rm -f "$NAME" >/dev/null 2>&1 || true' EXIT

for i in $(seq 1 30); do docker exec "$NAME" sh -c 'nc -z localhost 3050' 2>/dev/null && break; sleep 1; done
sleep 20
echo "== 2.5.9-$MODE"
{ echo "create database 'localhost:/tmp/red.fdb' user 'SYSDBA' password 'masterkey' default character set ${CS:-NONE}; set list on; set bail off;"; cat "$SQL"; } | docker exec -i "$NAME" /usr/local/firebird/bin/isql -q 2>&1 || true
