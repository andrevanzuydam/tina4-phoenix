#!/usr/bin/env bash
# The engine's own .epp files must come out of gpre exactly the same before and after the fix.
# Usage:
#   epp-baseline.sh save    <source-dir> <baseline-dir>   # after a build without the fix
#   epp-baseline.sh compare <source-dir> <baseline-dir>   # after a build with the fix
# Hashes temp/Release/<path>.cpp for every src/<path>.epp. Exit 0 when nothing changed.
set -euo pipefail

MODE="${1:?save|compare}"; SRC="$(cd "${2:?source dir}" && pwd)"; BASE="${3:?baseline dir}"
cd "$SRC"

# Only .epp files this build actually preprocesses; some (e.g. utilities/rebuild) aren't built on every platform.
built_epps() {
  for epp in $(find src -name '*.epp' | sort); do
    rel="${epp#src/}"; [[ -f "temp/Release/${rel%.epp}.cpp" ]] && echo "$epp"
  done
}

hash_all() {
  local n=0 total
  total=$(find src -name '*.epp' | wc -l | tr -d ' ')
  for epp in $(built_epps); do
    rel="${epp#src/}"; out="temp/Release/${rel%.epp}.cpp"
    printf '%s  %s\n' "$(shasum -a 256 "$out" | cut -d' ' -f1)" "$out"
    n=$((n + 1))
  done
  [[ $n -gt 0 ]] || { echo "no generated sources found (build first)" >&2; exit 2; }
  echo "# $n of $total .epp files preprocessed by this build, $(git log --oneline -1 | cut -c1-60)" >&2
}

case "$MODE" in
  save)
    mkdir -p "$BASE"
    hash_all > "$BASE/epp-sha256.txt"
    for epp in $(built_epps); do rel="${epp#src/}"; mkdir -p "$BASE/$(dirname "$rel")"; cp "temp/Release/${rel%.epp}.cpp" "$BASE/${rel%.epp}.cpp"; done
    echo "saved $(wc -l < "$BASE/epp-sha256.txt" | tr -d ' ') hashes and copies to $BASE"
    ;;
  compare)
    hash_all > "$BASE/epp-sha256.after.txt"
    if diff -u "$BASE/epp-sha256.txt" "$BASE/epp-sha256.after.txt"; then
      echo "PASS  all $(wc -l < "$BASE/epp-sha256.txt" | tr -d ' ') generated engine sources are byte-for-byte unchanged"
    else
      echo "FAIL  generated engine sources changed - diff a file against its copy in $BASE"; exit 1
    fi
    ;;
  *) echo "usage: $0 save|compare <source-dir> <baseline-dir>" >&2; exit 2 ;;
esac
