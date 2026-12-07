#!/bin/bash
# Runs inside ubuntu:24.04: builds /work/<tree> with upstream CI's Ubuntu recipe.
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
if ! command -v unzip >/dev/null; then
  apt-get update -qq
  apt-get install -y -qq build-essential clang autoconf automake libtool libtool-bin libtomcrypt1 libtomcrypt-dev libtommath1 libtommath-dev libicu-dev zlib1g-dev libncurses-dev cmake unzip >/dev/null
fi
for t in master fix; do
  echo "== $(date +%T) building $t"
  cd /work/$t
  [ -f gen/Makefile ] || CC=clang CXX=clang++ ./autogen.sh --enable-binreloc --prefix=/opt/firebird > /work/$t-configure.log 2>&1
  make -j8 > /work/$t-make.log 2>&1
  echo "== $(date +%T) $t built: $(ls gen/Release/firebird/bin/isql)"
done
