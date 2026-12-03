#!/usr/bin/env bash
# #735 Services API must attach to security db with unicode.
# Adds users with non-ASCII first/middle/last names through the Services API,
# (a) with gsec, Firebird's own client for it, and (b) with firebird-driver sending
# UTF-8 bytes, then reads the names back over a UTF8 SQL connection.
set -euo pipefail
FB_ROOT="${FB_ROOT:-$HOME/.local/firebird6/server}"
export FIREBIRD="$FB_ROOT" LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8
HERE="$(cd "$(dirname "$0")/../.." && pwd)"
AUTH=(-user SYSDBA -password masterkey)
GSEC=("$FB_ROOT/bin/gsec" "${AUTH[@]}" -database localhost/3056:security.db)
ISQL=("$FB_ROOT/bin/isql" -q "${AUTH[@]}" -ch utf8)

echo "-- isql: $("$FB_ROOT/bin/isql" -z </dev/null 2>/dev/null | head -1 | sed 's/^ISQL Version: //'), $(uname -sm)"
echo "-- names sent: first=Žluťoučký middle=Ångström last=Müller-Ødegård (UTF-8 terminal)"

for u in T735_GSEC T735_DRV; do "${GSEC[@]}" -delete $u >/dev/null 2>&1 || true; done

echo; echo "(a) gsec -add over the Services API"
"${GSEC[@]}" -add T735_GSEC -pw t735pass -fname 'Žluťoučký' -mname 'Ångström' -lname 'Müller-Ødegård' && echo "    gsec: OK"

echo; echo "(b) firebird-driver add_user with UTF-8 strings, no UTF8 flag in the attach"
(cd "$HERE/../bench" && uv run python -I - <<'EOF'
import sys; sys.path.insert(0, "../triage")
import fb
from firebird.driver import driver_config
driver_config.get_server("fb6").encoding.value = "utf-8"
with fb.server() as srv:
    srv.user.add(user_name="T735_DRV", password="t735pass",
                 first_name="Žluťoučký", middle_name="Ångström", last_name="Müller-Ødegård")
    print("    driver: OK")
EOF
) 2>&1 | grep -vE 'deallocator|^-- services' || true

echo; echo "Read back over SQL (UTF8 connection):"
printf "set list on;\nselect sec\$user_name, sec\$first_name, sec\$middle_name, sec\$last_name,\n       octet_length(sec\$first_name) first_name_bytes\nfrom sec\$users where sec\$user_name starting with 'T735';\n" \
  | "${ISQL[@]}" localhost/3056:employee

for u in T735_GSEC T735_DRV; do "${GSEC[@]}" -delete $u >/dev/null 2>&1 || true; done
