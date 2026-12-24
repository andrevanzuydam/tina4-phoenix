#!/usr/bin/env bash
# Two isql sessions on one database, steps in a fixed order, for bugs that need a second connection
# or a second process (Classic, embedded). Each step is sent to one session; then the runner waits up to
# $WAIT seconds (default 5) for that session to answer, and reports "WAITING" if it doesn't - a hang or a
# lock wait shows up that way, and the next steps still run.
#
#   phoenix/qa/two-conn.sh <steps> [tag ...]           tags as for old-red.sh: 3 4 5, or 3.0.14 ...
#   MASTER=/path/to/engine/root phoenix/qa/two-conn.sh <steps> master
#   MODE=classic|super    classic (default): both sessions embedded, two processes, ServerMode = Classic.
#                         super: a SuperServer in the container, both sessions through localhost.
#
# Steps file: one step per line, "A <sql>" or "B <sql>" (a statement ends in ';' as in isql). Lines
# starting with '#' are comments. The database is created first, UTF8, dialect 3; both sessions connect
# to it before the first step. Output: each step, then what that session printed for it.
set -euo pipefail
STEPS="$(cd "$(dirname "${1:?steps file}")" && pwd)/$(basename "$1")"; shift
TAGS=("$@"); [[ $# -eq 0 ]] && TAGS=(3 4 5)
MODE=${MODE:-classic}; WAIT=${WAIT:-5}
HERE="$(cd "$(dirname "$0")" && pwd)"

# The part that runs where isql is: $1 = firebird root, $2 = work dir, $3 = mode, $4 = steps file.
inner() {
  local R=$1 W=$2 M=$3 S=$4 db; local -a pids=()
  export FIREBIRD=$R ISC_USER=SYSDBA ISC_PASSWORD=masterkey
  if [[ $M == classic ]]; then
    db=$W/t.fdb
    # the engine reads firebird.conf from $FIREBIRD (a throwaway container, or a copy of the root)
    grep -q '^ServerMode = Classic' "$R/firebird.conf" || echo 'ServerMode = Classic' >> "$R/firebird.conf"
  else
    db=localhost:$W/t.fdb
    local sec; sec=$(ls "$R"/security*.fdb | head -1)
    echo "create or alter user SYSDBA password 'masterkey' using plugin Srp; commit;" | "$R/bin/isql" -q -user SYSDBA "$sec" >/dev/null 2>&1 || true
    "$R/bin/firebird" >/dev/null 2>&1 & pids+=($!); sleep 2
  fi
  echo "create database '$db' default character set utf8;" | "$R/bin/isql" -q >/dev/null
  for s in A B; do
    mkfifo $W/$s.in; : > $W/$s.out
    "$R/bin/isql" -q -user SYSDBA -password masterkey "$db" < $W/$s.in > $W/$s.out 2>&1 &
    pids+=($!)
  done
  exec 3>$W/A.in 4>$W/B.in
  echo 'set list on; set bail off;' >&3; echo 'set list on; set bail off;' >&4
  local n=0 who sql fd seen
  local pos_A=0 pos_B=0 pv
  while IFS= read -r line || [[ -n $line ]]; do
    [[ -z ${line// } || $line == \#* ]] && continue
    who=${line%% *}; sql=${line#* }; n=$((n+1))
    [[ $who == A ]] && fd=3 || fd=4
    printf '%s\n' "$sql" >&$fd
    printf "select 'step%s done' as mark from rdb\$database;\n" "$n" >&$fd
    echo "-- $n $who: $sql"
    seen=
    for i in $(seq 1 $((WAIT*10))); do grep -q "step$n done" $W/$who.out && { seen=1; break; }; sleep 0.1; done
    # print what this session wrote since last time, without the marks
    local out; pv=pos_$who; out=$(tail -c +$((${!pv}+1)) $W/$who.out | grep -v -E '^MARK +step[0-9]+ done$' | sed '/^[[:space:]]*$/d' || true)
    printf -v pos_$who %s $(wc -c < $W/$who.out)
    [[ -n $out ]] && sed 's/^/     /' <<< "$out"
    [[ -z $seen ]] && echo "     WAITING after ${WAIT}s"
    # a session that was waiting may have answered now: show it
    for o in A B; do [[ $o == $who ]] && continue
      local late; pv=pos_$o; late=$(tail -c +$((${!pv}+1)) $W/$o.out | grep -v -E '^MARK +step[0-9]+ done$' | sed '/^[[:space:]]*$/d' || true)
      if [[ -n $late ]]; then echo "     ($o answered meanwhile:)"; sed 's/^/     /' <<< "$late"; printf -v pos_$o %s $(wc -c < $W/$o.out); fi
    done
  done < "$S"
  exec 3>&- 4>&-; sleep 1; kill -9 "${pids[@]}" 2>/dev/null || true; wait 2>/dev/null || true
}

for t in "${TAGS[@]}"; do
  if [[ $t == master ]]; then
    R0="${MASTER:?set MASTER to an engine root}"; D=$(mktemp -d)
    # a private copy of the root so the conf change stays out of the real one
    cp -R "$R0" "$D/root"; echo "== master $MODE"
    ( declare -f inner > "$D/inner.sh"; env -u FIREBIRD_BOOT_BUILD WAIT=$WAIT "$BASH" -c "source $D/inner.sh; inner $D/root $D $MODE '$STEPS'" ) || true
    rm -rf "$D"; continue
  fi
  case "$t" in 5*|latest) PLAT=() ;; *) PLAT=(--platform linux/amd64) ;; esac
  echo "== $t $MODE"
  docker run --rm -i ${PLAT[@]+"${PLAT[@]}"} -v "$STEPS:/steps:ro" --entrypoint bash "firebirdsql/firebird:$t" -c \
    "$(declare -f inner); W=\$(mktemp -d); WAIT=$WAIT; inner /opt/firebird \$W $MODE /steps" || true
done
