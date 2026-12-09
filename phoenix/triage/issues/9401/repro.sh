#!/usr/bin/env bash
# issue 9401: restore from a truncated backup through the Services API (fbsvcmgr), as in the issue's manual steps.
# Usage: repro.sh <client engine root> <port> <server dir> [docker container holding <server dir>]
# SYSDBA/masterkey are local test credentials.
set -u
R="${1:?client root}"; P="${2:?port}"; DIR="${3:?server dir}"; C="${4:-}"
export FIREBIRD="$R"; unset FIREBIRD_BOOT_BUILD
ISQL=("$R/bin/isql" -q -user SYSDBA -password masterkey)
SVC=("$R/bin/fbsvcmgr" "localhost/$P:service_mgr" -user SYSDBA -password masterkey)
on_server() { if [[ -n "$C" ]]; then docker exec "$C" sh -c "$1"; else sh -c "$1"; fi; }
on_server "rm -f $DIR/src.fdb $DIR/src.fbk $DIR/full.fbk $DIR/restored.fdb"
cat <<SQL | "${ISQL[@]}"
create database 'localhost/$P:$DIR/src.fdb' page_size 16384;
create table t (id integer not null primary key, payload varchar(200));
commit;
insert into t (id, payload)
with recursive r (n) as (select 1 from rdb\$database union all select n + 1 from r where n < 200)
select (a.n - 1) * 200 + b.n,
       uuid_to_char(gen_uuid()) || uuid_to_char(gen_uuid()) || uuid_to_char(gen_uuid()) || uuid_to_char(gen_uuid())
from r a cross join r b where a.n <= 100;
commit;
set list on;
select rdb\$get_context('SYSTEM','ENGINE_VERSION') as engine, count(*) as source_rows from t;
SQL
"${SVC[@]}" action_backup dbname "$DIR/src.fdb" bkp_file "$DIR/src.fbk"; echo "backup rc=$?"
on_server "cp $DIR/src.fbk $DIR/full.fbk; n=\$(wc -c < $DIR/src.fbk); t=\$((n * 6 / 10)); truncate -s \$t $DIR/src.fbk 2>/dev/null || dd if=$DIR/full.fbk of=$DIR/src.fbk bs=1 count=0 seek=\$t 2>/dev/null; echo \"truncated \$n -> \$(wc -c < $DIR/src.fbk)\""
out=$("${SVC[@]}" action_restore res_replace dbname "$DIR/restored.fdb" bkp_file "$DIR/src.fbk" 2>&1); rc=$?
echo "restore from truncated: rc=$rc output=[${out}]"
printf "set list on;\nselect mon\$shutdown_mode as shutdown_mode, (select count(*) from t) as restored_rows from mon\$database;\n" | "${ISQL[@]}" "localhost/$P:$DIR/restored.fdb" 2>&1
out=$("${SVC[@]}" action_restore res_replace dbname "$DIR/restored.fdb" bkp_file "$DIR/full.fbk" 2>&1); rc=$?
echo "control restore from full: rc=$rc output=[${out}]"
printf "set list on;\nselect mon\$shutdown_mode as shutdown_mode, (select count(*) from t) as restored_rows from mon\$database;\n" | "${ISQL[@]}" "localhost/$P:$DIR/restored.fdb" 2>&1
out=$("${SVC[@]}" action_restore res_replace verbose dbname "$DIR/restored.fdb" bkp_file "$DIR/full.fbk" 2>&1); rc=$?
echo "second effect, verbose restore from full: rc=$rc lines=$(echo "$out" | wc -l | tr -d ' ') cant_format=$(echo "$out" | grep -c "can't format") first=[$(echo "$out" | head -2 | tr '\n' ' ')]"
