# Generate sweep-r1.sql: CAST shapes (with parameters) placed in many contexts.
import itertools
shapes = [
 "cast(? as integer)", "cast(? as varchar(10))", "cast(? as numeric(10,2))", "cast(? as date)",
 "cast(? as dnn)", "cast(? as dv)", "cast(? as type of column t.n)",
 "cast(id + ? as varchar(10))", "cast(v || ? as varchar(30))", "cast(? || v as varchar(30))",
 "cast(case when id = ? then 'a' else 'b' end as varchar(5))",
 "cast(case when 1 = 1 then ? else v end as varchar(30))",
 "cast(case when 1 = 1 then v else ? end as integer)",
 "cast(case when 1 = 1 then ? else 1 end as varchar(5))",
 "cast(iif(id = 1, ?, n) as integer)", "cast(iif(? = 1, id, 2) as varchar(5))",
 "cast(coalesce(?, id) as varchar(10))", "cast(coalesce(v, ?) as varchar(30))",
 "cast(nullif(id, ?) as varchar(10))", "cast(decode(?, 1, 'x', 'y') as varchar(5))",
 "cast(decode(id, ?, 'x', 'y') as varchar(5))", "cast(decode(id, 1, ?, v) as varchar(30))",
 "cast(substring(v from ? for ?) as varchar(10))", "cast(trim(? from v) as varchar(10))",
 "cast(upper(v) || ? as varchar(30))", "cast(dateadd(? day to dt) as varchar(30))",
 "cast(dt + ? as date)", "cast(n * ? as integer)", "cast(abs(?) as integer)",
 "cast(char_length(?) as varchar(10))", "cast(cast(? as integer) as varchar(10))",
 "cast(case when 1 = 1 then cast(? as integer) else ? end as varchar(10))",
 "cast((select first 1 id from t where id = ?) as varchar(10))",
 "cast(? as varchar(10) character set utf8)", "cast(? as blob sub_type text)",
 "cast(? as boolean)", "cast(? as timestamp with time zone)", "cast(? as decfloat(16))",
 "cast(? as int128)", "cast(? as char(3))",
 "cast(ts at time zone ? as varchar(40))", "cast(? as date format 'YYYY-MM-DD')",
 "cast(dt as varchar(20) format 'YYYY-MM-DD')",
]
ctx = [
 "select {X} from t",
 "select id from t where {X} is not null",
 "select id from t where id = {X}",
 "select id from t where v = {X}",
 "select id from t where {X} = ?",
 "select id from t where ? = {X}",
 "select id from t where {X} in (?, 'x')",
 "select id from t where id in ({X}, ?)",
 "select id from t where {X} between ? and ?",
 "select coalesce({X}, ?) from t",
 "select case when 1 = 1 then {X} else ? end from t",
 "select iif(id = 1, {X}, ?) from t",
 "select {X} || ? from t",
 "select id from t order by {X}",
 "select max(id) from t group by {X}",
 "select count(*) from t having count(*) = {X}",
 "select (select {X} from rdb$database) from t",
 "select x from (select {X} as x from t)",
 "select id from t where exists (select 1 from rdb$database where {X} is not null)",
]
dml = [
 "update t set v = {X} where id = 99",
 "update t set n = {X} where id = 99",
 "insert into t (v) values ({X})",
 "insert into t (id) values ({X})",
 "update or insert into t (id, v) values (99, {X}) matching (id)",
 "merge into t using rdb$database on t.id = 99 when matched then update set v = {X} when not matched then insert (id, v) values (99, {X})",
 "update t set v = v where id = 99 returning {X}",
]
named = [
 "select id from t where cast(case when 1 = 1 then :a else :a end as varchar(10)) = 'x' and id = :a",
 "select id from t where cast(iif(1 = 1, :a, :a) as varchar(10)) = 'x' or n = :a",
 "select id from t where cast(coalesce(:a, :a) as varchar(10)) = 'x' and id = :a",
 "select cast(case when 1 = 1 then :a else :a end as varchar(10)) from t where id = :a",
 "select cast(:a as varchar(10)), :a from t where id = :a",
 "select id from t where cast(case when 1 = 1 then :a else :b end as integer) = 1 and v = :a and dt = :b",
 "select id from t where cast(decode(id, 1, :a, :a) as integer) = 1 and v = :a",
 "select id from t where cast(upper(:a) as varchar(5)) = 'x' and id = :a",
 "select id from t where cast(:a || :a as varchar(5)) = 'x' and id = :a",
 "select id from t where cast(-:a as integer) = 1 and n = :a",
 "select id from t where cast(case when 1 = 1 then :a else :a end as varchar(10)) = 'x' and dt = :a",
 "select id from t where cast(case when 1 = 1 then :a else :a end as integer) = 1 and ts = :a",
]
extra = [
 "select cast(upper(?) as integer) from t",
 "select cast(case when 1 = 1 then upper(?) else ? end as integer) from t",
 "select cast(case when 1 = 1 then ? else ? end as varchar(10)) from t",
 "select cast(case when 1 = 1 then ? + ? else ? end as varchar(10)) from t",
 "select cast(case when 1 = 1 then substring(? from ? for ?) else ? end as varchar(10)) from t",
 "select cast(case when 1 = 1 then trim(? from ?) else ? end as varchar(10)) from t",
 "select cast(case when 1 = 1 then ? at time zone ? else ? end as varchar(40)) from t",
 "select cast(case when 1 = 1 then -? else ? end as varchar(10)) from t",
 "select cast(case when 1 = 1 then ? || ? else ? end as integer) from t",
 "select cast(case when 1 = 1 then upper(?) else ? end as date) from t",
 "select cast(case when 1 = 1 then gen_id(g, ?) else ? end as varchar(10)) from t",
 "select cast(case when 1 = 1 then extract(year from ?) else ? end as varchar(10)) from t",
 "select cast(decode(?, ?, ?, ?) as integer) from t",
 "select cast(decode(?, 1, ?, ?) as varchar(10)) from t",
 "select cast(list(?, ?) as varchar(10)) from t",
 "select cast(case when 1 = 1 then list(?) else ? end as varchar(10)) from t",
 "select cast(case when 1 = 1 then ? else ? end as varchar(10) character set utf8 collate unicode_ci) from t where v = 'abc'",
 "select cast(case when 1 = 1 then ? else ? end as dnn) from t",
 "select cast(case when 1 = 1 then ? else ? end as blob sub_type binary) from t",
 "select cast(case when 1 = 1 then ? else ? end as varchar(32765)) from t",
 "select cast(case when 1 = 1 then ? else ? end as varchar(32765) character set utf8) from t",
 "select cast(case when 1 = 1 then ? else ? end as char(32767)) from t",
 "select cast(case when 1 = 1 then ? else ? end as time with time zone) from t",
 "select cast(case when 1 = 1 then ? else ? end as decfloat(34)) from t",
 "select cast(case when 1 = 1 then ? else ? end as numeric(38,4)) from t",
 "select cast(case when 1 = 1 then ? else ? end as date format 'YYYY') from t",
 "select cast(case when 1 = 1 then ? else ? end as varchar(10)) from rdb$database where ? = 1",
 "select cast(case when 1 = 1 then ? else null end as varchar(10)) from t",
 "select cast(case ? when 1 then ? else ? end as varchar(10)) from t",
 "select cast(case ? when ? then ? else ? end as varchar(10)) from t",
 "select cast(case when ? then ? else ? end as varchar(10)) from t",
 "select cast(iif(?, ?, ?) as integer) from t",
 "update or insert into t (id, v) values (99, cast(case when 1 = 1 then ? else ? end as varchar(5))) matching (id)",
 "merge into t using rdb$database on t.id = 99 when matched then update set v = cast(iif(1 = 1, ?, ?) as varchar(5)) when not matched then insert (id, v) values (99, cast(iif(1 = 1, ?, ?) as varchar(5)))",
 "update t set v = v where id = 99 returning cast(case when 1 = 1 then ? else ? end as varchar(5))",
]
stmts = []
seen = set()
def add(s):
    if s not in seen:
        seen.add(s); stmts.append(s)
for c in ctx + dml:
    for s in shapes:
        add(c.replace("{X}", s))
for s in named + extra:
    add(s)
hdr = """create domain dnn integer not null;
create domain dv varchar(7);
create sequence g;
create table t (id integer, bi bigint, n numeric(10,2), d double precision, v varchar(20),
  dt date, ts timestamp with time zone, b blob sub_type text, bo boolean, u varchar(10) character set utf8);
insert into t values (1, 10, 2.50, 1.5, 'abc', date '2026-12-09', timestamp '2026-12-09 10:00:00 UTC', 'blob', true, 'x');
commit;
set planonly;
set sqlda_display on;
"""
import sys
with open(sys.argv[1], "w") as f:
    f.write(hdr)
    for s in stmts:
        f.write(s + ";\n")
    f.write("set sqlda_display off;\nset planonly;\n")
# runtime: single-column selects through EXECUTE STATEMENT, values 1/'1'
vals_sets = {"int": "1", "str": "'1'"}
with open(sys.argv[2], "w") as f:
    f.write(hdr.replace("set planonly;\nset sqlda_display on;\n", ""))
    f.write("set list on;\nset term ^;\n")
    for s in stmts:
        if not s.startswith("select") or ":a" in s or ":b" in s or "order by" in s and False:
            continue
        n = s.count("?")
        if n == 0: continue
        for k, v in vals_sets.items():
            body = s.replace("'", "''")
            f.write("execute block returns (r varchar(200)) as begin for execute statement ('%s') (%s) into r do suspend; end^\n" % (body, ", ".join([v]*n)))
    f.write("set term ;^\n")
print(len(stmts))
