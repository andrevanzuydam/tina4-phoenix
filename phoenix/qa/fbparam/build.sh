#!/usr/bin/env bash
# Build fbparam against an engine root's client library: phoenix/qa/fbparam/build.sh [engine root]
R="${1:-/Users/mac/projects/phoenix-slots/m/gen/Release/firebird}"
cd "$(dirname "$0")" && cc -O1 -Wall -o fbparam fbparam.c -I"$R/include" -L"$R/lib" -lfbclient -Wl,-rpath,"$R" && echo "built $(pwd)/fbparam against $R"
