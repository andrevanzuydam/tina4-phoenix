"""Tests for WITH CHECK OPTION on a view whose source is a procedure (#3191).

    uv run --project phoenix/bench python phoenix/fixes/view-check-option-procedure/test.py <engine root>

Uses the tree's own isql, embedded, one database per case - so a crash shows as isql's exit code
(139 = SIGSEGV), and it takes the engine with it. Exit code = failed cases.
"""
import os
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
ENV = {k: v for k, v in os.environ.items() if k != "FIREBIRD_BOOT_BUILD"} | {"FIREBIRD": str(ROOT)}
ISQL = str(ROOT / "bin/isql")

SETUP = """create table t (rc int);
insert into t values (1);
set term ^;
create procedure p returns (rc int) as begin rc = 1; suspend; end^
create procedure pa (x int) returns (rc int) as begin rc = x; suspend; end^
set term ;^
create view vp as select rc from p;
commit;
"""

REFUSED = "error: Only one table allowed for VIEW WITH CHECK OPTION"

# name, statements, expected outcome of the last statement, a check query and its expected answer
CASES = [
    # #3191 itself - today the engine crashes here
    ("3191-procedure", "create view v2 as select rc from p where rc > 0 with check option", REFUSED, None, None),
    ("procedure-args", "create view v2 as select rc from pa(1) where rc > 0 with check option", REFUSED, None, None),
    ("procedure-alias", "create view v2 as select x.rc from p x where x.rc > 0 with check option", REFUSED, None, None),
    ("alter-to-procedure", "create view v2 as select rc from t where rc > 0 with check option;\n"
                           "alter view v2 as select rc from p where rc > 0 with check option", REFUSED,
     "select count(*) from v2", "1"),
    # controls - must work as before (a view over a procedure-based view is accepted today and isn't this bug)
    ("view-on-procedure-view", "create view v2 as select rc from vp where rc > 0 with check option", "ok", None, None),
    ("table", "create view v2 as select rc from t where rc > 0 with check option", "ok",
     "select count(*) from v2", "1"),
    ("table-check-works", "create view v2 as select rc from t where rc > 0 with check option;\n"
                          "insert into v2 values (-5)", "error: CHECK", "select count(*) from t", "1"),
    ("view-on-view", "create view v1 as select rc from t;\n"
                     "create view v2 as select rc from v1 where rc > 0 with check option", "ok",
     "select count(*) from v2", "1"),
    ("procedure-no-check", "create view v2 as select rc from p where rc > 0", "ok", "select count(*) from v2", "1"),
]


def isql(script, db=None):
    args = [ISQL, "-q", "-user", "SYSDBA"] + ([str(db)] if db else [])
    return subprocess.run(args, input=script, capture_output=True, text=True, env=ENV)


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        for i, (name, sql, want, query, answer) in enumerate(CASES):
            db = Path(work) / f"d{i}.fdb"
            setup = isql(f"create database '{db}';\n{SETUP}")
            if setup.stderr.strip():
                print(f"SETUP {name}: {setup.stderr.strip()[:120]}")
                failed += 1
                continue
            *before, last = sql.split(";\n")
            if before:
                isql("".join(f"{s};\n" for s in before) + "commit;\n", db)
            run = isql(f"{last};\ncommit;\n", db)
            if run.returncode < 0 or run.returncode > 128:
                got = f"crash (isql exit {run.returncode})"
            else:
                err = " | ".join(l.strip() for l in run.stderr.splitlines() if l.strip() and not l.startswith("After line"))
                got = "error: " + err if err else "ok"
            ok = got == "ok" if want == "ok" else (got.startswith("error:") and want[len("error: "):] in got)
            if ok and query:
                out = isql(f"set heading off;\n{query};\n", db).stdout.split()
                ok = out[:1] == [answer]
                got += f" / {query} -> {out[:1]}"
            failed += not ok
            print(f"{'PASS' if ok else 'FAIL'}  {name:<24} {got[:110]}")
    print(f"{len(CASES) - failed} passed, {failed} failed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
