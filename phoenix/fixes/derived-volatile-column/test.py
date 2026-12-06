"""Tests for a derived table column whose value changes at each evaluation (#2667).

    uv run --project phoenix/bench python phoenix/fixes/derived-volatile-column/test.py <engine root>

Uses the tree's own isql, embedded, one database. A derived table column made of GEN_ID, NEXT VALUE FOR,
RAND() or GEN_UUID() must give one value per row however often it's referenced, and a WHERE on it must test
that same value (one GEN_ID call per row). A deterministic column next to it still uses its index.
Exit code = failed cases.
"""
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
ENV = {k: v for k, v in os.environ.items() if k != "FIREBIRD_BOOT_BUILD"} | {"FIREBIRD": str(ROOT)}
ISQL = str(ROOT / "bin/isql")

SETUP = """
create table t (id int primary key, x int);
commit;
insert into t values (1, 10);
insert into t values (2, 20);
insert into t values (3, 30);
commit;
"""


def q(sql):
    return f"select cast(({sql}) as varchar(200)) r from rdb$database;"


def seq(name, sql):
    """Run `sql` after a fresh sequence g at 0; R is its first column."""
    return f"recreate sequence g;\ncommit;\n{sql}"


CASES = [
    ("2667-as-reported", seq("", "select f || '/' || f r from (select gen_id(g, 1) as f from rdb$database);"), "1/1"),
    ("f-and-f-plus-1", seq("", "select f || '/' || (f + 1) r from (select gen_id(g, 1) as f from rdb$database);"), "1/2"),
    ("f-plus-1-first", seq("", "select (f + 1) || '/' || f r from (select gen_id(g, 1) as f from rdb$database);"), "2/1"),
    ("next-value-for", seq("", "select f || '/' || f r from (select next value for g as f from rdb$database);"), "1/1"),
    ("rand", "select iif(f = f2, 'same', 'diff') r from (select f, f as f2 from (select rand() as f from rdb$database));", "same"),
    ("gen-uuid", "select iif(f = f2, 'same', 'diff') r from (select f, f as f2 from (select gen_uuid() as f from rdb$database));", "same"),
    ("inside-expression", seq("", "select f || '/' || f r from (select gen_id(g, 1) * 10 + 1 as f from rdb$database);"), "11/11"),
    ("per-row", seq("", "select cast(list(f || '=' || f, ',') as varchar(200)) r from (select gen_id(g, 1) as f from t order by id);"), "1=1,2=2,3=3"),
    ("one-call-per-row", seq("", "select cast(list(f, ',') as varchar(200)) || ':' || gen_id(g, 0) r from (select gen_id(g, 1) as f from t);"), "1,2,3:3"),
    ("where-tests-returned-value", seq("", "select cast(list(f, ',') as varchar(200)) || ':' || gen_id(g, 0) r from (select gen_id(g, 1) as f from t) where f > 0;"), "1,2,3:3"),
    ("where-even", seq("", "select cast(list(f, ',') as varchar(200)) r from (select gen_id(g, 1) as f from t) where mod(f, 2) = 0;"), "2"),
    ("with-subquery", seq("", "select f || '/' || f || ':' || gen_id(g, 0) r from (select gen_id(g, 1) f, (select 1 from rdb$database) s from rdb$database) where f > 0;"), "1/1:1"),
    ("cte", seq("", "with c as (select gen_id(g, 1) as f from rdb$database) select f || '/' || f r from c;"), "1/1"),
    ("joined", seq("", "select cast(list(t.id || '-' || d.f || '-' || d.f, ',') as varchar(200)) r from t join (select gen_id(g, 1) as f from rdb$database) d on 1 = 1 where t.id = 1;"), "1-1-1"),
    # deterministic derived tables are unchanged
    ("deterministic-column", q("select list(d.y || '/' || d.y, ',') from (select x + 1 as y from t order by id) d"), "11/11,21/21,31/31"),
    ("deterministic-function", q("select d.y from (select abs(-5) as y from rdb$database) d"), "5"),
    ("current-timestamp", "select iif(a = b, 'same', 'diff') r from (select ts a, ts b from (select current_timestamp ts from rdb$database));", "same"),
]

PLANS = [
    # a deterministic column of a wrapped derived table still gets its condition and its index
    ("index-beside-gen-id", "select * from (select id, gen_id(g, 1) f from t) d where d.id = 2", "INDEX"),
    ("plain-derived", "select * from (select id, x from t) d where d.id = 2", "INDEX"),
]


def isql(script, db=None):
    args = [ISQL, "-q", "-user", "SYSDBA"] + ([str(db)] if db else [])
    return subprocess.run(args, input=script, capture_output=True, text=True, env=ENV)


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        db = Path(work) / "t.fdb"
        run = isql(f"create database '{db}';\n{SETUP}")
        if run.returncode or run.stderr.strip():
            print("setup failed:", run.stderr)
            return 99
        for name, script, want in CASES:
            out = isql(f"set list on;\n{script}\n", db)
            m = re.search(r"^R\s+(.*?)\s*$", out.stdout, re.M)
            got = m.group(1) if m else (" ".join(out.stderr.split())[:100] or "(no row)")
            ok = got == want
            failed += not ok
            print(f"{'ok  ' if ok else 'FAIL'} {name}: {got}" + ("" if ok else f" (want {want})"))
        isql("create sequence g;\ncommit;\n", db)
        for name, query, want in PLANS:
            lines = [l for l in isql(f"set planonly;\n{query};\n", db).stdout.splitlines() if l.startswith("PLAN")]
            plan = lines[-1] if lines else "(no plan)"
            ok = want in plan
            failed += not ok
            print(f"{'ok  ' if ok else 'FAIL'} {name}: {plan[:120]}" + ("" if ok else f" (want {want})"))
    total = len(CASES) + len(PLANS)
    print(f"{total - failed}/{total} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
