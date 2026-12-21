#!/bin/bash
# matrix.sh <build>: what each ALTER leaves behind. One database and one isql per case.
R=/work/$1/gen/Release/firebird; [ -x $R/bin/isql ] || R=/work/$1/gen/Debug/firebird; export FIREBIRD=$R; D=/tmp/v5w/m.fdb; mkdir -p /tmp/v5w; unset FIREBIRD_BOOT_BUILD
one() { # label, column definition, alter clauses, final column, value
 rm -f $D
 cat > /tmp/v5w/c.sql <<SQL
create database '$D' default character set utf8;
create domain d_win varchar(10) character set win1250 collate win_cz;
create table t (id int, $2);
commit;
insert into t values (1, '$5');
commit;
alter table t $3;
commit;
set heading off;
select 'R', trim(c.rdb\$character_set_name)||'/'||trim(l.rdb\$collation_name)||'/'||f.rdb\$field_length from rdb\$relation_fields r join rdb\$fields f on f.rdb\$field_name=r.rdb\$field_source join rdb\$character_sets c on c.rdb\$character_set_id=f.rdb\$character_set_id join rdb\$collations l on l.rdb\$character_set_id=c.rdb\$character_set_id and l.rdb\$collation_id=coalesce(r.rdb\$collation_id,f.rdb\$collation_id,0) where r.rdb\$relation_name='T' and r.rdb\$field_name='$4';
select 'V', hex_encode(cast(cast($4 as varchar(20) character set utf8) as varchar(40) character set octets)) from t;
SQL
 out=$($R/bin/isql -q -ch utf8 -user SYSDBA -i /tmp/v5w/c.sql 2>&1); x=$?
 printf '%-34s %s\n' "$1" "$(echo "$out" | awk '/^R /{printf "%s ",$2} /^V /{printf "value=%s ",$2} /^(Statement failed|-)/{printf "%s | ",$0}') $([ $x -ge 128 ] && echo "CRASH exit $x")"
}
echo "=== $1  $($R/bin/isql -z -q </dev/null 2>&1 | head -1)"
one "named charset"             "v varchar(10) character set win1250" "alter v type varchar(10) character set utf8" V "žába"
one "no charset"                "v varchar(10) character set win1250" "alter v type varchar(12)" V "žába"
one "no charset, own collation" "v varchar(10) character set win1250 collate win_cz" "alter v type varchar(12)" V "žába"
one "domain column, no charset" "v d_win" "alter v type varchar(12)" V "žába"
one "rename, no charset"        "v varchar(10) character set win1250 collate win_cz" "alter v to v2, alter v2 type varchar(12)" V2 "žába"
one "rename, named charset"     "v varchar(10) character set win1250" "alter v to v2, alter v2 type varchar(12) character set utf8" V2 "žába"
one "default, no charset"       "v varchar(10) character set win1250 collate win_cz" "alter v set default 'x', alter v type varchar(12)" V "žába"
one "default, named charset"    "v varchar(10) character set win1250" "alter v set default 'x', alter v type varchar(12) character set utf8" V "žába"
one "default, utf8 column"      "v varchar(10)" "alter v set default 'x', alter v type varchar(12)" V "žába"
one "type twice"                "v varchar(10) character set win1250" "alter v type varchar(12), alter v type varchar(14)" V "žába"
one "int to varchar"            "v int" "alter v type varchar(12)" V "7"
one "int to varchar, renamed"   "v int" "alter v to v2, alter v2 type varchar(12)" V2 "7"
one "to nchar"                  "v varchar(10) character set utf8" "alter v type nchar varying(12)" V "abc"
one "text blob"                 "v blob sub_type text character set win1250" "alter v type blob sub_type text" V "žába"
one "add then type"             "v varchar(10)" "add w varchar(5) character set win1250, alter w type varchar(6)" W "žába"
rm -f $D
