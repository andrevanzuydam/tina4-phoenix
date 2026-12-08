#!/usr/bin/env bash
# Run an isql script on released Firebird versions, embedded, in the official Docker images -
# the "red before the fixing commit" for a "fixed" claim, without building anything.
#
#   phoenix/qa/old-red.sh <script.sql> [tag ...]      default tags: 3 4 5 (latest 3.0, 4.0, 5.0)
#   phoenix/qa/old-red.sh <script.sql> 3.0.9 4.0.1 5.0.0
#   MASTER=/path/to/engine/root phoenix/qa/old-red.sh <script.sql> 3 5 master
#
# The script runs against a fresh database (dialect 3, UTF8 or $OLDRED_CHARSET) created first; it must not
# create its own; a CONNECT to '/tmp/red.fdb' (a second attachment) works on every tag, master included. Tags: https://hub.docker.com/r/firebirdsql/firebird/tags -
# 5.x runs natively on arm64, 3.x and 4.x under amd64 emulation (slower, same results).
# "master" runs the same script on the local engine root in $MASTER (embedded).
set -euo pipefail
SQL="$(cd "$(dirname "${1:?script.sql}")" && pwd)/$(basename "$1")"; shift
TAGS=("${@:-3 4 5}"); [[ $# -eq 0 ]] && TAGS=(3 4 5)
HEAD="create database '/tmp/red.fdb' user SYSDBA default character set ${OLDRED_CHARSET:-UTF8}; set list on; set bail off;"
for t in "${TAGS[@]}"; do
  if [[ "$t" == master ]]; then
    R="${MASTER:?set MASTER to an engine root}"
    D=$(mktemp -d); trap 'rm -rf "$D"' EXIT
    echo "== master ($("$R/bin/isql" -z -q </dev/null 2>&1 | head -1 | sed 's/ISQL Version: //'))"
    { echo "${HEAD//\/tmp\/red.fdb/$D/red.fdb}"; sed "s|/tmp/red.fdb|$D/red.fdb|g" "$SQL"; } | env -u FIREBIRD_BOOT_BUILD FIREBIRD="$R" "$R/bin/isql" -q -user SYSDBA 2>&1 || true
    continue
  fi
  case "$t" in 5*|latest) PLAT=() ;; *) PLAT=(--platform linux/amd64) ;; esac
  echo "== $t"
  { echo "$HEAD"; cat "$SQL"; } | docker run --rm -i ${PLAT[@]+"${PLAT[@]}"} --entrypoint sh "firebirdsql/firebird:$t" -c \
    '/opt/firebird/bin/isql -z -q </dev/null 2>&1 | head -1 | sed "s/ISQL Version: /   /"; /opt/firebird/bin/isql -q -user SYSDBA 2>&1' || true
done
