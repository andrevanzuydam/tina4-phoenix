#!/usr/bin/env bash
# run.sh <script.sql> <engine root|tag...> - fresh database DEFAULT CHARACTER SET UTF8 COLLATION $COLL (default UNICODE_CI_AI),
# isql -ch $CH (default UTF8). Engine roots run embedded; anything else is a firebirdsql/firebird Docker tag.
SQL=$1; shift
COLL=${COLL-UNICODE_CI_AI}; CH=${CH-UTF8}
HEAD="create database '/tmp/red.fdb' user SYSDBA default character set UTF8 ${COLL:+collation $COLL};"
for t in "$@"; do
 if [[ -d $t ]]; then D=$(mktemp -d)
  echo "== $t"; { echo "${HEAD//\/tmp\/red.fdb/$D/red.fdb}"; cat "$SQL"; } | env -u FIREBIRD_BOOT_BUILD FIREBIRD=$t $t/bin/isql -q -user SYSDBA ${CH:+-ch $CH} 2>&1; rm -rf "$D"; continue; fi
 case $t in 5*) P=();; *) P=(--platform linux/amd64);; esac
 echo "== $t"; { echo "$HEAD"; cat "$SQL"; } | docker run --rm -i ${P[@]+"${P[@]}"} --entrypoint /opt/firebird/bin/isql firebirdsql/firebird:$t -q -user SYSDBA ${CH:+-ch $CH} 2>&1
done
