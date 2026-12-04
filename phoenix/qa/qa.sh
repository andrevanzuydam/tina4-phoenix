#!/usr/bin/env bash
# Run firebird-qa on this Mac against a built Firebird tree, set up the way
# firebird-qa's Docker image sets up its server (docker/setup.sh).
#
#   phoenix/qa/qa.sh setup <engine root> <port>    configure the tree as a QA server
#   phoenix/qa/qa.sh start <engine root>           start its server
#   phoenix/qa/qa.sh stop  <engine root>           stop it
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
port_of() { sed -n 's/^RemoteServicePort = //p' "$1/firebird.conf"; }

case "${1:-}" in
  setup)
    R=$(root "${2:-}"); P="${3:?port}"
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

security.db = $(dir_secDb)/security6.fdb
{
	RemoteAccess = true
	DefaultDbCachePages = 256
}
EOF
    cat "$QA_SRC/files/qa-databases.conf" >> "$R/databases.conf"
    mkdir -p "$R/examples/empbuild/qa" && chmod -R u+rwX "$R/examples/empbuild"
    # Local test credentials, as in the Docker image.
    printf "create or alter user SYSDBA password 'masterkey';\ncommit;\nquit;\n" \
      | FIREBIRD="$R" "$R/bin/isql" -q -user sysdba "$R/security6.fdb"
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
    [[ -f "$R/firebird.pid" ]] && { kill "$(cat "$R/firebird.pid")" 2>/dev/null || true; rm -f "$R/firebird.pid"; }
    echo stopped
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
      "${@:-tests/}"
    ;;

  *) sed -n '2,13p' "$0"; exit 2 ;;
esac
