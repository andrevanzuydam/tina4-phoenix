"""Tests for column privileges granted after a procedure, trigger or statement was compiled (#5392).

    uv run --project phoenix/bench python phoenix/fixes/column-security-class-cache/test.py <engine root>

Embedded, one process, so every attachment shares the metadata cache as on SuperServer. The first GRANT on
a column gives it its own security class; requests compiled before must check that class, not the table's
default one they were compiled with (DSQL statements check at prepare, so only cached routines and
triggers are affected). REVOKE must take effect too, and other users gain nothing.
Exit code = failed cases.
"""
import os
import sys
import tempfile
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
os.environ["FIREBIRD"] = str(ROOT)
os.environ.pop("FIREBIRD_BOOT_BUILD", None)

from firebird.driver import connect, create_database, driver_config  # noqa: E402

driver_config.fb_client_library.value = str(ROOT / "lib/libfbclient.dylib")

SETUP = [
    "create table t (i integer, j integer)",
    "create table t2 (k integer)",
    "create table log (x integer)",
    "commit",
    "insert into t values (1, 1)",
    "create procedure p_upd as begin update t set i = i + 1; end",
    "create procedure p_sel returns (r integer) as begin select i from t into :r; suspend; end",
    "create trigger t2_ai for t2 after insert as begin update t set i = new.k; end",
    "grant execute on procedure p_upd to test",
    "grant execute on procedure p_sel to test",
    "grant insert on t2 to test",
    "commit",
]


def ddl(con, sql):
    if sql == "commit":
        con.commit()
    else:
        con.execute_immediate(sql)


def as_test(db, sql, fetch=False):
    con = connect(str(db), user="TEST")
    try:
        cur = con.cursor()
        cur.execute(sql)
        out = cur.fetchone()[0] if fetch else "ok"
        con.commit()
        return str(out)
    except Exception as e:
        msg = " ".join(str(e).split())
        return "denied" if "no permission" in msg else msg[:90]
    finally:
        con.close()


def main():
    failed = 0
    results = []
    with tempfile.TemporaryDirectory() as work:
        db = Path(work) / "t.fdb"
        own = create_database(str(db), user="SYSDBA")
        for sql in SETUP:
            ddl(own, sql)

        # compile everything as TEST before any column grant
        results.append(("procedure-before-grant", as_test(db, "execute procedure p_upd"), "denied"))
        results.append(("trigger-before-grant", as_test(db, "insert into t2 values (5)"), "denied"))
        results.append(("select-before-grant", as_test(db, "select r from p_sel", True), "denied"))

        # a grant on t.i to someone else gives TEST nothing
        own.execute_immediate("grant update(i) on t to other")
        own.commit()
        results.append(("grant-to-other-user", as_test(db, "execute procedure p_upd"), "denied"))

        own.execute_immediate("grant update(i) on t to test")
        own.execute_immediate("grant select on t to test")
        own.commit()
        results.append(("5392-procedure-after-grant", as_test(db, "execute procedure p_upd"), "ok"))
        results.append(("trigger-after-grant", as_test(db, "insert into t2 values (5)"), "ok"))
        results.append(("table-select-grant-after-compile", as_test(db, "select r from p_sel", True), "5"))
        results.append(("direct-update", as_test(db, "update t set i = 3"), "ok"))
        results.append(("other-column-still-denied", as_test(db, "update t set j = 2"), "denied"))

        own.execute_immediate("revoke update(i) on t from test")
        own.commit()
        results.append(("procedure-after-revoke", as_test(db, "execute procedure p_upd"), "denied"))
        results.append(("trigger-after-revoke", as_test(db, "insert into t2 values (6)"), "denied"))
        own.close()

    for name, got, want in results:
        ok = got == want
        failed += not ok
        print(f"{'ok  ' if ok else 'FAIL'} {name}: {got}" + ("" if ok else f" (want {want})"))
    print(f"{len(results) - failed}/{len(results)} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
