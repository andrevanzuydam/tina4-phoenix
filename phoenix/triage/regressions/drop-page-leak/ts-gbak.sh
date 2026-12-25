#!/bin/bash
# Steps of firebird-qa functional/tablespace/test_gbak_ts_file_already_exists, cut down, through a server.
#   ts-gbak.sh <engine root> <port>
R=$1; P=$2; S=/private/tmp/claude-501/s/708443145185/scratchpad/tsg-$(basename $R); rm -rf $S; mkdir -p $S
export ISC_USER=SYSDBA ISC_PASSWORD=masterkey; DB=localhost/$P:$S/test.fdb
echo "create database '$DB'; commit;" | $R/bin/isql -q
q() { echo "$1" | $R/bin/isql -q $DB 2>&1 | grep -v "^$" | sed "s/^/   [$2] /"; }
q "create tablespace TS_EXIST file '$S/ts_exist.dat'; commit; create table T_EXIST (id int) tablespace TS_EXIST; commit; insert into T_EXIST select row_number() over() from rdb\$types rows 100; commit;" create
$R/bin/gbak -b $DB $S/a.fbk 2>&1 | sed 's/^/   [gbak1] /'
if [ "${RESTORES:-1}" = 1 ]; then
  RS=localhost/$P:$S/restored.fdb
  $R/bin/gbak -c $S/a.fbk $RS -TS TS_EXIST $S/ts_exist.dat 2>&1 | head -2 | sed 's/^/   [restore-ts] /'; rm -f $S/restored.fdb
  $R/bin/gbak -c $S/a.fbk $RS -TS_ORIG 2>&1 | head -2 | sed 's/^/   [restore-orig] /'; rm -f $S/restored.fdb
  mkdir -p $S/sub; printf placeholder > $S/sub/ts_rel.dat
  (cd $S && $R/bin/gbak -c $S/a.fbk $RS -TS TS_EXIST sub/ts_rel.dat 2>&1 | head -2 | sed 's/^/   [restore-rel] /'); rm -f $S/restored.fdb
  $R/bin/gbak -c $S/a.fbk localhost/$P:$S/ctl.fdb -TS TS_EXIST $S/ts_ctl.dat 2>&1 | head -2 | sed 's/^/   [restore-ctl] /'
  echo "select count(*) from T_EXIST;" | $R/bin/isql -q localhost/$P:$S/ctl.fdb 2>&1 | tr -s ' \n' ' ' | sed 's/^/   [ctl] /'; echo
fi
q "drop table T_EXIST; drop tablespace TS_EXIST; commit;" drop
q "create tablespace TSA file '$S/a.dat'; create tablespace TSB file '$S/b.dat'; commit; create table TA (id int) tablespace TSA; create table TB (id int) tablespace TSB; commit; insert into TA values(1); insert into TB values(2); commit;" create2
q "select rdb\$relation_id, rdb\$page_type, rdb\$tablespace_id, rdb\$page_number from rdb\$pages where rdb\$relation_id >= 128; select rdb\$tablespace_id, rdb\$tablespace_name from rdb\$tablespaces;" pages
$R/bin/gbak -b $DB $S/b.fbk 2>&1 | sed 's/^/   [gbak2] /'; echo "   gbak2 rc=$?"
