#!/usr/bin/env bash
# Build Firebird from a source tree on macOS, the way upstream CI does (main.yml, build-macos).
# Usage: phoenix/build/macos.sh <source-dir> [jobs]
# Runs at low priority. Output goes to stdout - run it under nohup and tail the log.
set -euo pipefail

SRC="$(cd "${1:?usage: macos.sh <source-dir> [jobs]}" && pwd)"
JOBS="${2:-8}"

# glibtool, not Apple's libtool; and never inherit a Firebird root from the shell.
export LIBTOOLIZE=glibtoolize LIBTOOL=glibtool
unset FIREBIRD FIREBIRD_LOCK FIREBIRD_MSG FIREBIRD_TMP FIREBIRD_BOOT_BUILD

cd "$SRC"
start=$(date +%s)
step() { printf '\n=== %s  %s  (%d min in)\n' "$(date '+%H:%M:%S')" "$*" $(( ($(date +%s) - start) / 60 )); }

step "source: $(git log --oneline -1)  build $(sed -n 's/.*FB_BUILD_NO "\(.*\)"/\1/p' src/jrd/build_no.h)"
step "submodules (vcpkg)"
git submodule update --init

step "autogen / configure"
./autogen.sh --with-builtin-tommath --with-builtin-tomcrypt

# configure runs vcpkg but carries on if a port fails; without vcpkg's libc++ the compile
# only dies much later with "'string' file not found". Stop here instead.
LIBCXX=$(ls -d "$SRC"/vcpkg_installed/*/include/c++/v1 2>/dev/null | head -1 || true)
if [[ -z "$LIBCXX" ]]; then
  echo "vcpkg did not install libc++ headers (vcpkg_installed/*/include/c++/v1)." >&2
  echo "Check vcpkg/buildtrees/libcxx/*-err.log; on a newer Xcode see 'macOS: libc++ port' in the firebird-phoenix skill." >&2
  exit 1
fi
echo "libc++ headers: $LIBCXX"

step "make -j$JOBS"
nice -n 10 make -j"$JOBS"

step "make tests -j$JOBS"
nice -n 10 make tests -j"$JOBS"

step "make run_tests"
make run_tests

step "done - binaries in $SRC/gen/Release/firebird"
ls "$SRC/gen/Release/firebird/bin"
