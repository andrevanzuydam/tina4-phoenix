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
#   phoenix/qa/qa.sh compare <label base> <label fix>
#                                                  failing tests by name, both directions; refuses
#                                                  runs that stopped early or ran different tests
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
    # A new engine copy has no firebird.log yet; tests that read it through the service
    # (intl/test_non_ascii_firebird_and_trace_utf8) then fail with "fopen failed".
    touch "$R/firebird.log"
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
    # A run that stopped early is no baseline: firebird-qa skips everything after 5 errors in a
    # row, usually because a test took the server down (2026-12-21, gh_9471 on an unfixed engine).
    CUT=$(grep -o 'consecutive errors reached' "$D/out/junit.xml" 2>/dev/null | wc -l | tr -d ' ')
    [[ "$CUT" != 0 ]] && echo "== INCOMPLETE RUN: $CUT tests skipped after consecutive errors - don't compare it"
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

  compare)
    python3 - "$RUNS/${2:?label base}/out/junit.xml" "$RUNS/${3:?label fix}/out/junit.xml" <<'PY'
import sys, xml.etree.ElementTree as ET
def load(p):
    r, cut = {}, 0
    for c in ET.parse(p).getroot().iter('testcase'):
        k = c.get('classname', '') + '::' + c.get('name', '')
        s = 'passed'
        for x in c:
            if x.tag in ('failure', 'error'): s = 'failed'
            elif x.tag == 'skipped' and s != 'failed':
                s = 'skipped'; cut += 'consecutive errors reached' in (x.get('message') or '')
        r[k] = 'failed' if r.get(k) == 'failed' else s
    return r, cut
a, ca = load(sys.argv[1]); b, cb = load(sys.argv[2])
if ca or cb:
    sys.exit(f'REFUSED: a run stopped early (skipped after consecutive errors: base {ca}, fix {cb}). Find the test that took the server down and run again.')
def show(t, l):
    print(f'{t}: {len(l)}'); [print('  ' + x) for x in sorted(l)]
F = lambda r: {k for k, v in r.items() if v == 'failed'}
print(f'base {len(a)} tests, {len(F(a))} failed; fix {len(b)} tests, {len(F(b))} failed')
show('failed only with the fix', {k for k in F(b) - F(a) if k in a})
show('failed only on the base', {k for k in F(a) - F(b) if k in b})
show('only in one run', set(a) ^ set(b))
show('skipped in one run only', {k for k in set(a) & set(b) if (a[k] == 'skipped') != (b[k] == 'skipped')})
PY
    ;;

  *) sed -n '2,17p' "$0"; exit 2 ;;
esac
