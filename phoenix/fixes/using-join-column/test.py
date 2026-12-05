"""Tests for the unqualified column of a JOIN ... USING / NATURAL JOIN (#5327).

    uv run --project phoenix/bench python phoenix/fixes/using-join-column/test.py <engine root> [<baseline engine root>]

Uses the tree's own isql, embedded, one database. Plans: a condition on the unqualified USING column must be able
to use the index of the side it equals (inner, left, right), as a qualified one does. Results: every join type,
NULL keys, mixed types and chains give the same rows as the COALESCE they stand for. With a baseline engine, the
described type of every USING column (isql's SQLDA display) must be the same on both; the underlying
name may change from COALESCE to the real column where the COALESCE is replaced, and is listed. Exit code = failed cases.
"""
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
BASE = Path(sys.argv[2]).resolve() if len(sys.argv) > 2 else None

SETUP = """
create sequence g;
create table t1 (x int, y int);
create table t2 (x int);
insert into t1 select mod(i, 3), i from (select gen_id(g, 1) i from rdb$types a, rdb$types b union all select 1 from rdb$database where 1 = 0 rows 50000);
insert into t2 select mod(i, 20) from (select gen_id(g, 1) i from rdb$types union all select 1 from rdb$database where 1 = 0 rows 20);
insert into t1 values (null, -1);
insert into t2 values (null);
create table ta (k int not null, a varchar(5));
create table tb (k int, b varchar(5));
create table tc (k bigint, c varchar(5));
create table tv (s varchar(5), v int);
create table tw (s varchar(10), w int);
insert into ta values (1, 'a1'); insert into ta values (2, 'a2');
insert into tb values (2, 'b2'); insert into tb values (3, 'b3'); insert into tb values (null, 'bn');
insert into tc values (2, 'c2'); insert into tc values (4, 'c4');
insert into tv values ('p', 1); insert into tv values ('q', 2);
insert into tw values ('q', 20); insert into tw values ('r', 30);
commit;
create index t1_x_y on t1 (x, y);
create index t2_x on t2 (x);
commit;
"""

PLANS = [
    ("5327-qualified", "select count(*) from t1 a join t2 b on a.x = b.x where b.x = 0", 'INDEX ("PUBLIC"."T2_X")'),
    ("5327-left-using", "select count(*) from t2 b left join t1 a using (x) where x = 0", 'JOIN ("B" INDEX ("PUBLIC"."T2_X")'),
    ("5327-inner-using", "select count(*) from t1 a join t2 b using (x) where x = 0", 'INDEX ("PUBLIC"."T2_X")'),
    ("natural-join", "select count(*) from t1 a natural join t2 b where x = 0", "INDEX"),
    ("right-using", "select count(*) from t1 a right join t2 b using (x) where x = 0", 'JOIN ("B" INDEX ("PUBLIC"."T2_X")'),
    ("full-using-keeps-coalesce", "select count(*) from t2 b full join t1 a using (x) where x = 0", "NATURAL"),
]

def q(sql):
    return f"select coalesce(cast(({sql}) as varchar(200)), '<null>') r from rdb$database"

def lst(sel):
    return q(f"select list(r, ' ') from ({sel} order by 1) as d (r)")

CASES = [
    ("inner-count", q("select count(*) from t1 a join t2 b using (x) where x = 0"), "16666"),
    ("left-count", q("select count(*) from t2 b left join t1 a using (x) where x = 0"), "16666"),
    ("inner-rows", lst("select k || ':' || a || ':' || b from ta join tb using (k)"), "2:a2:b2"),
    ("left-rows", lst("select coalesce(k, '-') || ':' || a || ':' || coalesce(b, '-') from ta left join tb using (k)"), "1:a1:- 2:a2:b2"),
    ("right-rows", lst("select coalesce(k, '-') || ':' || coalesce(a, '-') || ':' || b from ta right join tb using (k)"), "-:-:bn 2:a2:b2 3:-:b3"),
    ("full-rows", lst("select coalesce(k, '-') || ':' || coalesce(a, '-') || ':' || coalesce(b, '-') from ta full join tb using (k)"), "-:-:bn 1:a1:- 2:a2:b2 3:-:b3"),
    ("left-null-key", lst("select coalesce(k, '-') || ':' || b from tb left join ta using (k)"), "-:bn 2:b2 3:b3"),
    ("where-on-left", lst("select k || ':' || a from ta left join tb using (k) where k = 1"), "1:a1"),
    ("where-on-right", lst("select k || ':' || b from ta right join tb using (k) where k = 3"), "3:b3"),
    ("where-null-left", lst("select coalesce(b, '-') from tb left join ta using (k) where k is null"), "bn"),
    ("mixed-types", lst("select k || ':' || c from ta join tc using (k)"), "2:c2"),
    ("mixed-lengths-left", lst("select s || ':' || coalesce(w, '-') from tv left join tw using (s)"), "p:- q:20"),
    ("chain-three", lst("select k || ':' || a || ':' || b || ':' || c from ta join tb using (k) join tc using (k)"), "2:a2:b2:c2"),
    ("chain-left-left", lst("select k || ':' || coalesce(b, '-') || ':' || coalesce(c, '-') from ta left join tb using (k) left join tc using (k)"), "1:-:- 2:b2:c2"),
    ("full-then-inner", lst("select coalesce(k, '-') || ':' || c from ta full join tb using (k) join tc using (k)"), "2:c2"),
    ("natural-rows", lst("select k || ':' || a || ':' || c from ta natural join tc"), "2:a2:c2"),
    ("group-by-using", lst("select k || '=' || count(*) from ta left join tb using (k) group by k"), "1=1 2=1"),
]

DESCRIBE = [
    "select k from ta join tb using (k)",
    "select k from ta left join tb using (k)",
    "select k from tb left join ta using (k)",
    "select k from ta right join tb using (k)",
    "select k from ta full join tb using (k)",
    "select k from ta join tc using (k)",
    "select s from tv join tw using (s)",
    "select x from t1 join t2 using (x)",
    "select k from ta natural join tc",
]


def isql(root, script, db=None):
    env = {k: v for k, v in os.environ.items() if k != "FIREBIRD_BOOT_BUILD"} | {"FIREBIRD": str(root)}
    args = [str(root / "bin/isql"), "-q", "-user", "SYSDBA"] + ([str(db)] if db else [])
    return subprocess.run(args, input=script, capture_output=True, text=True, env=env)


def describe(root, db):
    out = isql(root, "set sqlda_display on;\nset planonly;\n" + "".join(f"{s};\n" for s in DESCRIBE), db)
    return [l.strip() for l in out.stdout.splitlines() if l.strip().startswith("01:") or "name:" in l]


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        db = Path(work) / "t.fdb"
        run = isql(ROOT, f"create database '{db}' default character set utf8;\n{SETUP}")
        if run.returncode or run.stderr.strip():
            print("setup failed:", run.stderr)
            return 99
        for name, query, want in PLANS:
            plan = " ".join(isql(ROOT, f"set planonly;\n{query};\n", db).stdout.split())
            ok = want in plan if name != "full-using-keeps-coalesce" else want in plan
            failed += not ok
            print(f"{'ok  ' if ok else 'FAIL'} {name}: {plan[:110]}" + ("" if ok else f" (want {want})"))
        for name, query, want in CASES:
            out = isql(ROOT, f"set list on;\n{query};\n", db)
            m = re.search(r"^R\s+(.*?)\s*$", out.stdout, re.M)
            got = m.group(1) if m else (" ".join(out.stderr.split())[:100] or "(no row)")
            ok = got == want
            failed += not ok
            print(f"{'ok  ' if ok else 'FAIL'} {name}: {got}" + ("" if ok else f" (want {want})"))
        total = len(PLANS) + len(CASES)
        if BASE:
            total += 1
            mine, base = describe(ROOT, db), describe(BASE, db)
            types = lambda d: [l for l in d if l.startswith("01:")]
            ok = types(mine) == types(base) and len(types(mine)) == len(DESCRIBE)
            failed += not ok
            print(f"{'ok  ' if ok else 'FAIL'} described-types-unchanged: {len(types(mine))} columns" + ("" if ok else f"\n  this: {types(mine)}\n  base: {types(base)}"))
            # The one expected difference: where the COALESCE is replaced, the column's underlying
            # name is the real column instead of COALESCE (the alias doesn't change).
            for m, b in zip(mine, base):
                if m != b:
                    print(f"     name: {b.split('alias:')[0].strip()} -> {m.split('alias:')[0].strip()} (alias {m.split('alias:')[1].strip()})")
    print(f"{total - failed}/{total} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
