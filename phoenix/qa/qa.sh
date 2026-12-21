#!/usr/bin/env bash
# Run firebird-qa on this Mac against a built Firebird tree, set up the way
# firebird-qa's Docker image sets up its server (docker/setup.sh).
#
#   phoenix/qa/qa.sh setup <engine root> <port>    configure the tree as a QA server
#   phoenix/qa/qa.sh start <engine root>           start its server
#   phoenix/qa/qa.sh stop  <engine root>           stop it, forcing it after 10 s, and end the
#                                                  engine's leftover client processes
#   phoenix/qa/qa.sh sweep [hours]                 end anything run from an engine under
#                                                  ~/projects/phoenix-engines older than <hours>
#                                                  (default 3): hung servers and orphaned clients
#   phoenix/qa/qa.sh run   <engine root> <label> [pytest args...]
#                                                  full suite (or the tests you name), in the
#                                                  foreground - run it under nohup and tail the log
#
# Engine trees live in ~/projects/phoenix-engines, runs in ~/projects/phoenix-qa-runs/<label>.
# QA source: ~/projects/firebird-qa (our fork; branch fix/pytest-9 until that's merged).
set -euo pipefail

QA_SRC="${QA_SRC:-$HOME/projects/firebird-qa}"
RUNS="${RUNS:-$HOME/projects/phoenix-qa-runs}"
VENV="$RUNS/venv"
unset FIREBIRD_BOOT_BUILD FIREBIRD_LOCK FIREBIRD_MSG FIREBIRD_TMP

root() { cd "${1:?engine root}" && pwd; }
ENGINES="${ENGINES:-$HOME/projects/phoenix-engines}"
# pids of processes started from <dir>/bin/ (optionally only those named <comm>)
pids_from() { ps -Ao pid=,command= | awk -v d="$1/bin/" 'index($2, d) == 1 { print $1 }'; }
end_pids() {
  [[ -z "$*" ]] && return 0
  kill "$@" 2>/dev/null || true
  for _ in 1 2 3 4 5 6 7 8 9 10; do
    local alive=""
    for p in "$@"; do kill -0 "$p" 2>/dev/null && alive="$alive $p"; done
    [[ -z "$alive" ]] && return 0
    sleep 1
  done
  kill -KILL $alive 2>/dev/null || true
}
port_of() { sed -n 's/^RemoteServicePort = //p' "$1/firebird.conf"; }

case "${1:-}" in
  setup)
    R=$(root "${2:-}"); P="${3:?port}"
    SEC=$(basename "$(ls "$R"/security[0-9].fdb | head -1)")
    # Same settings as docker/setup.sh, on our own port.
    cat > "$R/firebird.conf" <<EOF
BugcheckAbort = 1
ExternalFileAccess = Full
AuthServer = Srp, Legacy_Auth
UserManager = Srp, Legacy_UserManager
ReadConsistency = 0
WireCrypt = Enabled
ExtConnPoolSize = 10
ExtConnPoolLifeTime = 10
UseFileSystemCache = true
DefaultDbCachePages = 2048
MaxUnflushedWrites = -1
MaxUnflushedWriteTime = -1
StatementTimeout = 7200
KeyHolderPlugin = fbSampleKeyHolder
RemoteServicePort = $P
ParallelWorkers = 1
MaxParallelWorkers = 8
EOF
    printf 'Auto = true\nKeyRed=111\nKeyGreen = 119\n' > "$R/plugins/fbSampleKeyHolder.conf"
    cat > "$R/databases.conf" <<'EOF'
employee.fdb = $(dir_sampleDb)/employee.fdb
employee = $(dir_sampleDb)/employee.fdb

security.db = $(dir_secDb)/@SEC@
{
	RemoteAccess = true
	DefaultDbCachePages = 256
}
EOF
    sed -i "" "s/@SEC@/$SEC/" "$R/databases.conf"
    cat "$QA_SRC/files/qa-databases.conf" >> "$R/databases.conf"
    mkdir -p "$R/examples/empbuild/qa" && chmod -R u+rwX "$R/examples/empbuild"
    # Local test credentials, as in the Docker image.
    printf "create or alter user SYSDBA password 'masterkey';\ncommit;\nquit;\n" \
      | FIREBIRD="$R" "$R/bin/isql" -q -user sysdba "$R/$SEC"
    echo "configured $R for port $P"
    ;;

  start)
    R=$(root "${2:-}"); P=$(port_of "$R")
    if lsof -nP -iTCP:"$P" -sTCP:LISTEN >/dev/null 2>&1; then echo "port $P already in use"; exit 1; fi
    FIREBIRD="$R" nohup "$R/bin/firebird" > "$R/firebird.out" 2>&1 &
    echo $! > "$R/firebird.pid"
    for _ in $(seq 1 50); do
      lsof -nP -iTCP:"$P" -sTCP:LISTEN >/dev/null 2>&1 && { echo "firebird pid $(cat "$R/firebird.pid") on $P ($R)"; exit 0; }
      sleep 0.2
    done
    echo "firebird did not start; see $R/firebird.out" >&2; exit 1
    ;;

  stop)
    R=$(root "${2:-}")
    # The server first (a hung one ignores TERM, so end_pids forces it), then any client
    # a test left behind - hung fbsvcmgr/isql processes have spun at 100% CPU for a day.
    PIDS=$(pids_from "$R")
    [[ -f "$R/firebird.pid" ]] && PIDS="$PIDS $(cat "$R/firebird.pid")"
    end_pids $(echo $PIDS | tr ' ' '\n' | sort -u)
    rm -f "$R/firebird.pid"
    echo stopped
    ;;

  sweep)
    H="${2:-3}"
    # etime is [[dd-]hh:]mm:ss
    OLD=$(ps -Ao pid=,etime=,command= | awk -v d="$ENGINES/" -v h="$H" '
      index($3, d) == 1 {
        n = split($2, a, /[-:]/); s = 0
        if (n == 4) s = a[1]*86400 + a[2]*3600 + a[3]*60 + a[4]
        else if (n == 3) s = a[1]*3600 + a[2]*60 + a[3]
        else s = a[1]*60 + a[2]
        if (s > h*3600) print $1 }')
    [[ -n "$OLD" ]] && ps -o pid=,etime=,command= -p $(echo $OLD | tr ' ' ',') | cut -c1-120
    end_pids $OLD
    echo "swept $(echo $OLD | wc -w | tr -d ' ') process(es) older than ${H}h"
    ;;

  run)
    R=$(root "${2:-}"); LABEL="${3:?label}"; shift 3
    P=$(port_of "$R"); D="$RUNS/$LABEL"
    if [[ ! -x "$VENV/bin/pytest" ]]; then
      uv venv -q -p 3.12 "$VENV"
      VIRTUAL_ENV="$VENV" uv pip install -q -e "$QA_SRC" "pytest==9.2.0" pytest-md-report pytest-timeout
    fi
    rm -rf "$D"; mkdir -p "$D/out/tests"
    # The Docker image copies the whole checkout into its run folder; do the same.
    rsync -a --exclude .git --exclude out "$QA_SRC/" "$D/"
    cat > "$D/firebird-driver.conf" <<EOF
[firebird.driver]
servers = local

[DEFAULT]
host = localhost
user = SYSDBA
password = masterkey
encoding_errors = ignore

[local]
port = $P
fb_client_library = $R/lib/libfbclient.dylib
EOF
    cd "$D"
    HANG_IGNORES=(--ignore=tests/bugs/gh_8176_test.py)
    [[ -n "${QA_WITH_GH_8176:-}" ]] && HANG_IGNORES=()
    echo "== $(date '+%F %T') $LABEL: $R on port $P, firebird-qa $(git -C "$QA_SRC" rev-parse --short=8 HEAD)"
    # The same arguments as docker/run.sh.
    FIREBIRD="$R" nice -n 10 "$VENV/bin/pytest" \
      --server local --save-output --extend-xml --junitxml "$D/out/junit.xml" \
      --disable-warnings -vv --tb=long --basetemp="$D/tmp" \
      --md-report --md-report-flavor gfm --md-report-verbose 1 --md-report-color never \
      --md-report-output "$D/out/md_report.md" \
      --ignore=tests/functional/replication --ignore=tests/functional/basic/isql/test_08.py \
      -m "not replication and not encryption" --timeout 250 \
      `# macOS arm64 only: firebird-driver 2.1.2 passes isc_event_block()'s variadic names as` \
      `# fixed ctypes arguments and pytest segfaults (core_3095). Fixed on our fork's` \
      `# fix/macos-arm64-event-block; until that's released, both event tests are left out.` \
      --ignore=tests/bugs/core_3095_test.py --ignore=tests/bugs/core_5210_test.py \
      `# Hangs on this Mac with master 182205ff3e too (remote profiler session, gh_8176,` \
      `# 2026-12-04) - left out unless QA_WITH_GH_8176=1; fixed on fix/remote-profiler-hang.` \
      ${HANG_IGNORES[@]+"${HANG_IGNORES[@]}"} \
      "${@:-tests/}" || RC=$?
    # Clients a test left behind (not the server, which the caller stops)
    LEFT=$(pids_from "$R" | while read -r p; do [[ "$(ps -o comm= -p "$p")" == */firebird ]] || echo "$p"; done)
    [[ -n "$LEFT" ]] && { echo "== ending $(echo $LEFT | wc -w | tr -d ' ') leftover client(s)"; end_pids $LEFT; }
    # Keep only out/ (junit.xml, md_report.md, each test's output): the checkout copy and
    # tmp/ (test databases, up to 4 GB) are rebuilt by the next run. QA_KEEP=1 keeps them.
    if [[ -z "${QA_KEEP:-}" ]]; then
      cd "$RUNS"
      find "$D" -mindepth 1 -maxdepth 1 ! -name out -exec rm -rf {} +
    fi
    exit "${RC:-0}"
    ;;

  *) sed -n '2,13p' "$0"; exit 2 ;;
esac
