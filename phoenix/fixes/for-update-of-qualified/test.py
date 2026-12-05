"""Tests for FOR UPDATE OF with columns qualified by a table alias or name (#4070).

    uv run --project phoenix/bench python phoenix/fixes/for-update-of-qualified/test.py <engine root>

Embedded engine of the tree given. Each statement must prepare and return its row (the FOR UPDATE OF
list is accepted for compatibility and otherwise ignored). Exit code = failed cases.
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

BASE = "select r.id, r.name from t r where r.id = 1 order by r.id"
CASES = [
    # #4070 itself
    ("4070-alias", BASE + " for update of r.name", 1),
    ("alias-list", BASE + " for update of r.name, r.id", 1),
    ("mixed", BASE + " for update of r.name, id", 1),
    ("table-name", "select t.id from t where t.id = 1 for update of t.name", 1),
    ("with-lock", BASE + " for update of r.name with lock", 1),
    ("quoted", 'select "R".id from t "R" where "R".id = 1 for update of "R".name', 1),
    # controls - as before
    ("plain", BASE + " for update of name", 1),
    ("plain-list", BASE + " for update of name, id", 1),
    ("no-list", BASE + " for update", 1),
    ("no-for-update", BASE, 1),
    ("bad-syntax", BASE + " for update of r.", "error: SQL error code = -104"),
]


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        con = create_database(str(Path(work) / "f.fdb"), user="SYSDBA")
        con.execute_immediate("create table t (id int, name varchar(10))")
        con.commit()
        con.execute_immediate("insert into t values (1, 'a')")
        con.commit()
        for name, sql, want in CASES:
            cur = con.cursor()
            try:
                cur.execute(sql)
                got = cur.fetchone()[0]
            except Exception as e:
                got = "error: " + " | ".join(l.strip() for l in str(e).splitlines() if l.strip())
            con.rollback()
            ok = (isinstance(want, str) and isinstance(got, str) and want[len("error: "):] in got) or got == want
            failed += not ok
            print(f"{'PASS' if ok else 'FAIL'}  {name:<16} {str(got)[:90]}")
        con.drop_database()
    print(f"{len(CASES) - failed} passed, {failed} failed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
