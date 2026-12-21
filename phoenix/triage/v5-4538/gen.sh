#!/bin/bash
# $1 build  $2 route: type | domain
R=/work/$1/gen/Release/firebird; [ -x $R/bin/isql ] || R=/work/$1/gen/Debug/firebird; export FIREBIRD=$R; D=/tmp/v5w/x.fdb; mkdir -p /tmp/v5w; tail -4 $R/firebird.log; rm -f $D
if [ $2 = type ]; then A="type varchar(20) character set utf8"; else A="type d_utf"; fi
I="$R/bin/isql -q -ch utf8 -user SYSDBA"
echo "=== $1 via $2"
cat > /tmp/v5w/a.sql <<SQL
create database '$D' default character set utf8;
create domain d_utf varchar(20) character set utf8;
create table t (id int, note varchar(20) character set win1250);
create index t_note on t(note);
create table p (id int, note varchar(20) character set win1250 not null primary key);
commit;
insert into t values (1, _utf8 'žába'); insert into t values (2, 'Abc'); insert into t values (3, 'abc'); insert into t values (4, _utf8 'éa');
insert into p values (1, 'Abc'); insert into p values (2, 'abc');
commit;
alter character set utf8 set default collation unicode_ci;
commit;
alter table t alter column note $A;
commit;
alter table p alter column note $A;
commit;
SQL
$I -i /tmp/v5w/a.sql 2>&1 | grep -v '^$'
cat > /tmp/v5w/b.sql <<SQL
insert into t values (5, 'ABC');
insert into t values (6, 'ŽÁBA');
commit;
set list on;
select c.rdb\$collation_name coll, f.rdb\$character_set_id cs from rdb\$relation_fields rf join rdb\$fields f on f.rdb\$field_name=rf.rdb\$field_source join rdb\$collations c on c.rdb\$character_set_id=f.rdb\$character_set_id and c.rdb\$collation_id=coalesce(rf.rdb\$collation_id,f.rdb\$collation_id) where rf.rdb\$relation_name in ('T','P') and rf.rdb\$field_name='NOTE';
select (select count(*) from t where note='abc' plan (t index (t_note))) idx_abc, (select count(*) from t where note='abc' plan (t natural)) nat_abc,
 (select count(*) from t where note='žába' plan (t index (t_note))) idx_zaba, (select count(*) from t where note='žába' plan (t natural)) nat_zaba,
 (select count(*) from t where note>'d' plan (t index (t_note))) idx_gt, (select count(*) from t where note>'d' plan (t natural)) nat_gt from rdb\$database;
SQL
$I $D -i /tmp/v5w/b.sql 2>&1 | grep -v '^$'
$R/bin/gfix -v -full -user SYSDBA $D 2>&1; echo "gfix exit $?"; tail -4 $R/firebird.log; rm -f $D
