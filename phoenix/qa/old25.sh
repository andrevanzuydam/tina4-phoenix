#!/usr/bin/env bash
# old-red.sh adapted for Firebird 2.5.9 (jacobalberty/firebird:2.5.9-ss, amd64, /usr/local/firebird).
# 2.5 SuperServer on Linux has no embedded access, so the image's own entrypoint starts the server
# (SYSDBA password from ISC_PASSWORD) and the script runs over localhost against a fresh dialect-3 database.
#   old25.sh <script.sql>     (OLDRED_CHARSET defaults to UTF8)
set -euo pipefail
SQL="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
C=$(docker run -d --rm --platform linux/amd64 -e ISC_PASSWORD=masterkey jacobalberty/firebird:2.5.9-ss)
trap 'docker stop -t 2 "$C" >/dev/null' EXIT
sleep 15
echo "== 2.5.9-ss"
docker exec "$C" sh -c '/usr/local/firebird/bin/isql -z -q </dev/null 2>&1 | head -1 | sed "s/ISQL Version: /   /"'
{ echo "create database 'localhost:/tmp/red.fdb' default character set ${OLDRED_CHARSET:-UTF8}; set list on; set bail off;"; cat "$SQL"; } \
  | docker exec -i "$C" /usr/local/firebird/bin/isql -q -user SYSDBA -password masterkey 2>&1 || true
