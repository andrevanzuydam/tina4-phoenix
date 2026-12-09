#!/usr/bin/env bash
# Run one build's gpre and gpre_boot over every .epp file in a source tree, the way the build does,
# so two builds can be compared file by file without a clean rebuild.
#
# Usage: epp-sweep.sh <source-tree> <firebird-root> <db-dir> <out-dir>
#   <source-tree>    where the .epp files are (src/**/*.epp)
#   <firebird-root>  the build whose bin/gpre and bin/gpre_boot run, e.g. <slot>/gen/Release/firebird
#   <db-dir>         a build's gen/ folder: metadata.fdb and security.fdb are copied from it, so every
#                    run reads the same metadata and nothing in the build is touched
#   <out-dir>        gets <tool>/<mode>/<path>.cpp and .err for each file
# Modes: "build" uses the flags in builds/posix/make.rules (no -sql_dialect, so dialect 1);
# "d3" adds -sql_dialect 3, which is where the fix changes anything.
# Compare two sweeps with: diff -r <out-a> <out-b>
set -uo pipefail

SRC="$(cd "${1:?source tree}" && pwd)"; FB="$(cd "${2:?firebird root}" && pwd)"
DBS="$(cd "${3:?db dir}" && pwd)"; OUT="${4:?out dir}"
mkdir -p "$OUT"; OUT="$(cd "$OUT" && pwd)"
unset FIREBIRD_BOOT_BUILD FIREBIRD_LOCK FIREBIRD_MSG FIREBIRD_TMP
export FIREBIRD="$FB"

# The build runs gpre in gen/, where the .epp files find yachts.lnk and security.fdb.
CWD="$(mktemp -d "${TMPDIR:-/tmp}/eppsweep.XXXXXX")"
cp "$DBS/metadata.fdb" "$CWD/metadata.fdb"; chmod u+w "$CWD/metadata.fdb"
ln -s metadata.fdb "$CWD/yachts.lnk"
cp "$DBS/security.fdb" "$CWD/security.fdb"

flags_for() {   # builds/posix/make.rules: JRD_GPRE_FLAGS, OBJECT_GPRE_FLAGS, GPRE_FLAGS
  case "$1" in
    jrd/*) echo "-n -z -gds_cxx -ids" ;;
    isql/*|burp/*) echo "-m -z -n -ocxx" ;;
    *) echo "-m -z -n" ;;
  esac
}

cd "$CWD"
for tool in gpre gpre_boot; do
  for mode in build d3; do
    extra=""; [[ $mode == d3 ]] && extra="-sql_dialect 3"
    for epp in $(cd "$SRC/src" && find . -name '*.epp' | sed 's|^\./||' | sort); do
      out="$OUT/$tool/$mode/${epp%.epp}.cpp"; mkdir -p "$(dirname "$out")"
      # -z prints the version banner; keep only the messages so the two builds can be diffed.
      # A run that takes over a minute is stopped (exit 142): gpre can loop forever.
      perl -e 'alarm shift; exec @ARGV' 60 "$FB/bin/$tool" $(flags_for "$epp") $extra "$SRC/src/$epp" "$out" < /dev/null 2>&1 \
        | grep -v -i 'version' | sed "s|$SRC|@SRC@|g" > "${out%.cpp}.err"
      echo "exit ${PIPESTATUS[0]}" >> "${out%.cpp}.err"
    done
  done
done
cd /; rm -rf "$CWD"
# A stopped run is inconclusive: its .err only shows how far gpre got in the minute.
printf '%s: %s generated, %s with errors, %s stopped after a minute (inconclusive:%s)\n' "$OUT" \
  "$(find "$OUT" -name '*.cpp' | wc -l | tr -d ' ')" \
  "$(grep -L '^exit 0$' $(find "$OUT" -name '*.err') | wc -l | tr -d ' ')" \
  "$(grep -l '^exit 142$' $(find "$OUT" -name '*.err') | wc -l | tr -d ' ')" \
  "$(grep -l '^exit 142$' $(find "$OUT" -name '*.err') | sed "s|$OUT/| |" | tr -d '\n')"
