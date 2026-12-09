"""Generate the no-change sweep for issue 567: comparisons between every pair of numeric
types, as isql statements with plans and described types, so master and the fix can be
diffed statement by statement.

    python3 gen.py > sweep.sql
    isql -q -m -i sweep.sql <db>    (master and fix; then compare.py)

Every statement here prepares on master; most run there too. The fix may only change a
statement that fails on master with "numeric value is out of range".
"""
import itertools

# name, SQL type, values that fit it
TYPES = [
    ("sm",   "smallint",         ["32767", "-32768", "0", "1", "-1", "100"]),
    ("n42",  "numeric(4,2)",     ["327.67", "-327.68", "0", "1", "0.01", "1.5"]),
    ("n44",  "numeric(4,4)",     ["3.2767", "-3.2768", "0.0001", "1", "0.5"]),
    ("int",  "integer",          ["2147483647", "-2147483648", "0", "1", "2", "100"]),
    ("n92",  "numeric(9,2)",     ["21474836.47", "-21474836.48", "1", "1.5", "0.01", "100"]),
    ("n99",  "numeric(9,9)",     ["2.147483647", "-2.147483648", "0.000000001", "1", "0.5"]),
    ("big",  "bigint",           ["9223372036854775807", "-9223372036854775808", "0", "1",
                                  "92233720368547", "92233720368548", "99999999999999", "-99999999999999"]),
    ("n182", "numeric(18,2)",    ["92233720368547758.07", "-92233720368547758.08", "99999999999999.99",
                                  "-99999999999999.99", "92233720368547.75", "92233720368547.76", "1", "1.5", "0.01"]),
    ("n185", "numeric(18,5)",    ["92233720368547.75807", "-92233720368547.75808", "1", "1.5",
                                  "0.00001", "1.00001"]),
    ("n1818", "numeric(18,18)",  ["9.223372036854775807", "-9.223372036854775808", "0.5",
                                  "0.000000000000000001", "1"]),
    ("i128", "numeric(38,0)",    ["10000000000000000000000000000000000000", "-10000000000000000000000000000000000000",
                                  "99999999999999999999", "1", "0"]),
    ("n3810", "numeric(38,10)",  ["1000000000000000000000000000", "1.5", "0.0000000001", "1",
                                  "99999999999999.99"]),
    ("df",   "decfloat(16)",     ["1", "1.5", "99999999999999.99", "1E20", "-1E20"]),
    ("dbl",  "double precision", ["1", "1.5", "99999999999999.99", "1E20", "-1E20"]),
    ("vc",   "varchar(40)",      ["'1'", "'1.5'", "'99999999999999.99'", "'-32768'", "'0.00001'"]),
]
OPS = ["=", "<>", "<", "<=", ">", ">=", "is not distinct from", "is distinct from"]

out = []
w = out.append
w("set names utf8;")
w("set list off; set count off; set width plan 200;")
for name, typ, vals in TYPES:
    for prefix in ("t", "i"):
        w(f"create table {prefix}_{name} (id integer, v {typ});")
w("commit;")
for name, typ, vals in TYPES:
    w(f"create index i_{name}_v on i_{name} (v);")
    for prefix in ("t", "i"):
        for k, v in enumerate(vals, 1):
            w(f"insert into {prefix}_{name} values ({k}, {v});")
        w(f"insert into {prefix}_{name} values ({len(vals) + 1}, null);")
w("commit;")
w("set explain on;")
w("set sqlda_display on;")
w("set echo on;")

def stmt(s):
    w(s)

names = [t[0] for t in TYPES]
vals = {t[0]: t[2] for t in TYPES}
typs = {t[0]: t[1] for t in TYPES}

for a, b in itertools.product(names, names):
    for op in OPS:
        # nested loop, no index
        stmt(f"select count(*), sum(a.id * 100 + b.id) from t_{a} a cross join t_{b} b where a.v {op} b.v;")
    # equi-joins: hash join without an index, index lookups with one
    stmt(f"select count(*), sum(a.id * 100 + b.id) from t_{a} a join t_{b} b on a.v = b.v;")
    stmt(f"select count(*), sum(a.id * 100 + b.id) from t_{a} a join t_{b} b on a.v is not distinct from b.v;")
    stmt(f"select count(*), sum(a.id * 100 + b.id) from t_{a} a join i_{b} b on a.v = b.v;")
    stmt(f"select count(*), sum(a.id * 100 + b.id) from t_{a} a left join t_{b} b on a.v = b.v;")
    stmt(f"select count(*), sum(a.id * 100 + b.id) from t_{a} a full join t_{b} b on a.v = b.v;")
    # subqueries that become semi/anti joins
    stmt(f"select count(*), sum(a.id) from t_{a} a where a.v in (select v from t_{b});")
    stmt(f"select count(*), sum(a.id) from t_{a} a where exists (select * from t_{b} b where b.v = a.v);")
    stmt(f"select count(*), sum(a.id) from t_{a} a where not exists (select * from t_{b} b where b.v = a.v);")
    stmt(f"select count(*), sum(a.id) from t_{a} a where a.v = any (select v from t_{b});")
    stmt(f"select count(*), sum(a.id) from t_{a} a where a.v > all (select v from t_{b} where v is not null);")
    stmt(f"select count(*), sum(a.id) from t_{a} a where a.v not in (select v from t_{b} where v is not null);")
    # the right side as typed literals: through an index and without one
    for k, lit in enumerate(vals[b], 1):
        cl = f"cast({lit} as {typs[b]})"
        stmt(f"select count(*), sum(id) from t_{a} where v < {cl};")
        stmt(f"select count(*), sum(id) from t_{a} where v = {cl};")
        stmt(f"select count(*), sum(id) from i_{a} where v >= {cl};")
        stmt(f"select count(*), sum(id) from i_{a} where v = {cl};")
    lits = ", ".join(f"cast({lit} as {typs[b]})" for lit in vals[b])
    stmt(f"select count(*), sum(id) from t_{a} where v in ({lits});")
    stmt(f"select count(*), sum(id) from i_{a} where v in ({lits});")
    stmt(f"select count(*), sum(id) from t_{a} where v between cast({vals[b][-1]} as {typs[b]}) and cast({vals[b][0]} as {typs[b]});")
    # results whose type is derived from both sides - the fix must not touch these
    stmt(f"select a.id, b.id, iif(a.v < b.v, a.v, b.v), coalesce(a.v, b.v), nullif(a.v, b.v), "
         f"case when a.v = b.v then 1 else 0 end from t_{a} a cross join t_{b} b where a.id <= 2 and b.id <= 2 order by 1, 2;")
    stmt(f"select v from t_{a} union select v from t_{b} order by 1;")
    stmt(f"select max(v), min(v), count(distinct v) from (select v from t_{a} union all select v from t_{b});")
    stmt(f"select a.id, b.id, maxvalue(a.v, b.v), minvalue(a.v, b.v), decode(a.v, b.v, 'eq', 'ne') "
         f"from t_{a} a cross join t_{b} b where a.id <= 2 and b.id <= 2 order by 1, 2;")

# issue 567 itself and PSQL paths
w("set explain off;")
w("create domain d567 as numeric(16,5) default 0 check (value between -99999999999999.99 and +99999999999999.99);")
w("create table t567 (c d567);")
w("commit;")
w("insert into t567 values (1.00);")
w("insert into t567 values (99999999999999.99);")
w("select * from t567;")
w("rollback;")
w("set term ^;")
w("execute block returns (r varchar(20)) as declare x numeric(18,5) = 1; declare y numeric(18,2) = 99999999999999.99; "
  "begin if (x < y) then r = 'lt'; else r = 'ge'; suspend; end^")
w("set term ;^")
print("\n".join(out))
