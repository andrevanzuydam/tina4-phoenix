#!/usr/bin/env bash
# Issue 7076: doc/Using_OO_API mentions IBatch::CURRENT_VERSION but IdlFbInterfaces.h has none.
# Log recorded: Fixed - IdlFbInterfaces.h:2170 defines IBatch::CURRENT_VERSION = VERSION1.
# Source check. Expected: the installed header ($1/include/firebird/IdlFbInterfaces.h) and the source tree header both
# define CURRENT_VERSION inside class IBatch; the doc still uses IBatch::CURRENT_VERSION.
set -u; R="${1:?engine root}"; S=$(cd "$R/../../.." && pwd)
for H in "$R/include/firebird/IdlFbInterfaces.h" "$S/src/include/firebird/IdlFbInterfaces.h"; do
  echo "-- $H"
  awk '/^\tclass IBatch : /{f=1} f&&/CURRENT_VERSION/{print NR": "$0; exit}' "$H"
done
echo "-- doc mentions: $(grep -c 'IBatch::CURRENT_VERSION' $S/doc/Using_OO_API.html 2>/dev/null || grep -rl 'IBatch::CURRENT_VERSION' $S/doc | head -3)"
