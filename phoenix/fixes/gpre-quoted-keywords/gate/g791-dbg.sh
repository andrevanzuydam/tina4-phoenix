#!/bin/bash
# Issue 791 gate: debug build (--enable-developer, gcc) of fix/gpre-quoted-keywords 006d9341c6, inside fb9280.
# A clean build runs gpre_boot and gpre (both debug) over every .epp file in the tree.
set -uo pipefail
cd /work/g791-dbg
[ -f gen/Makefile ] || CC=gcc CXX=g++ ./autogen.sh --enable-binreloc --enable-developer --prefix=/opt/firebird > /work/g791-dbg-conf.log 2>&1
make -j4 > /work/g791-dbg-make.log 2>&1; echo "g791 dbg make exit $? $(date +%T)"
