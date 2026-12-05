"""Tests for the message raised when a view's WITH CHECK OPTION is violated (#1560).

    uv run --project phoenix/bench python phoenix/fixes/view-check-option/test.py <engine root>

Embedded engine of the tree given. The exit code is the number of failed cases.
"""
import os
import sys
import tempfile
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
os.environ["FIREBIRD"] = str(ROOT)
os.environ.pop("FIREBIRD_BOOT_BUILD", None)

from firebird.driver import create_database, driver_config  # noqa: E402

driver_config.fb_client_library.value = str(ROOT / "lib/libfbclient.dylib")

SETUP = [
    "create table works (empnum char(3) not null, pnum char(3) not null, hours decimal(5,0))",
    "create view subsp as select empnum, pnum, hours from works where empnum = 'E3' with check option",
    "create view subsp2 as select empnum, pnum, hours from subsp where hours > 10 with check option",
    "create table t (n int check (n > 0), m int, constraint m_pos check (m > 0))",
    "insert into works values ('E3', 'P2', 20)",
]

VIEW = 'Operation violates CHECK OPTION of view "PUBLIC"."SUBSP"'
VIEW2 = 'Operation violates CHECK OPTION of view "PUBLIC"."SUBSP2"'

# name, statement, (text the error must contain, text it must not contain), or "ok"
CASES = [
    # #1560 itself: no empty constraint name and double space, the view is named instead
    ("1560-update", "update subsp set empnum = 'E9' where pnum = 'P2'", (VIEW, "constraint  on")),
    ("insert", "insert into subsp values ('E9', 'P1', 5)", (VIEW, "constraint  on")),
    ("nested-own-check", "insert into subsp2 values ('E3', 'P1', 5)", (VIEW2, "constraint  on")),
    ("nested-base-check", "insert into subsp2 values ('E9', 'P1', 50)", (VIEW, "constraint  on")),
    ("still-trigger-line", "update subsp set empnum = 'E9'", ('At trigger "PUBLIC"."CHECK_', None)),
    # controls - table CHECK constraints keep their message and name
    ("table-unnamed", "insert into t values (0, 1)", ('Operation violates CHECK constraint "INTEG_', None)),
    ("table-named", "insert into t values (1, 0)",
     ('Operation violates CHECK constraint "M_POS" on view or table "PUBLIC"."T"', None)),
    ("view-ok-insert", "insert into subsp values ('E3', 'P3', 5)", "ok"),
    ("view-ok-update", "update subsp set hours = 30 where pnum = 'P2'", "ok"),
]


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        con = create_database(str(Path(work) / "v.fdb"), user="SYSDBA")
        for sql in SETUP:
            con.execute_immediate(sql)
            con.commit()
        for name, sql, want in CASES:
            got, state, code = "ok", None, None
            try:
                con.execute_immediate(sql)
            except Exception as e:
                got = " | ".join(line.strip() for line in str(e).splitlines() if line.strip())
                state, code = getattr(e, "sqlstate", None), getattr(e, "sqlcode", None)
            con.rollback()
            if want == "ok":
                ok = got == "ok"
            else:
                must, must_not = want
                # the SQLSTATE and SQLCODE stay those of a CHECK violation
                ok = must in got and (must_not is None or must_not not in got) and state == "23000" and code == -297
            failed += not ok
            extra = "" if want == "ok" or state is None else f"  [{state} {code}]"
            print(f"{'PASS' if ok else 'FAIL'}  {name:<20} {got:.110}{extra}" + ("" if ok else f"   (expected {want})"))
        con.drop_database()
    print(f"{len(CASES) - failed} passed, {failed} failed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
