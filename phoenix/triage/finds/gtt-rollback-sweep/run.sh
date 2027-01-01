#!/usr/bin/env bash
# usage: run.sh <engine root> <port> <rows>
R=$1; P=$2; N=$3; W=$(mktemp -d); DB=localhost/$P:$W/g.fdb; export ISC_USER=SYSDBA ISC_PASSWORD=masterkey
unset FIREBIRD FIREBIRD_BOOT_BUILD; I="$R/bin/isql -q"; G="$R/bin/gfix"
$I <<SQL
create database '$DB' page_size 16384;
create global temporary table t_gtt (id integer, s varchar(200)) on commit preserve rows;
set term ^;
create procedure p (n integer) returns (id integer) as begin id = 0; while (id < n) do begin id = id + 1; suspend; end end^
set term ;^
commit;
SQL
$I $DB <<SQL
set list on;
insert into t_gtt (id, s) select id, rpad('', 200, uuid_to_char(gen_uuid())) from p($N);
rollback;
select 'r1 before sweep' c, count(*) n from t_gtt;
commit;
shell echo "set transaction; commit;" | $I $DB;
shell $G -sweep $DB;
shell $R/bin/gstat -h $DB | grep -E "Oldest transaction|Next transaction";
select 'r2 after sweep' c, count(*) n from t_gtt;
SQL
rm -rf $W
