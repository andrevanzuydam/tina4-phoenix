R=/work/$1/gen/Release/firebird; export FIREBIRD=$R; D=/tmp/v5w/p.fdb; rm -f $D
$R/bin/isql -q -ch utf8 -user SYSDBA 2>&1 <<SQL | grep -v '^$'
create database '$D' default character set utf8;
set term ^;
create or alter package pk as begin constant c varchar(5) = 'abc'; end^
commit^
create or alter package pk as begin constant c varchar(6) = 'abcd'; end^
commit^
set term ;^
set heading off;
select 'PKG', f.rdb\$character_set_id, f.rdb\$field_length, pk.c from rdb\$constants k join rdb\$fields f on f.rdb\$field_name=k.rdb\$field_source and f.rdb\$schema_name=k.rdb\$field_source_schema_name;
SQL
echo "pkg $1 exit ${PIPESTATUS[0]}"; rm -f $D
