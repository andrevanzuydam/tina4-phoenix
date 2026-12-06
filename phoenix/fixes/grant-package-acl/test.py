"""Tests for GRANT on a table whose ACL already names a package (#5558).

    uv run --project phoenix/bench python phoenix/fixes/grant-package-acl/test.py <engine root>

Embedded, one process. After `grant select on t to package pk`, any later GRANT or REVOKE on T rebuilds its
ACL; `squeeze_acl` didn't know the package entry and stopped the engine ("bad ACL", bugcheck 293 - the whole
process aborts on 6.0). The ACL must keep the package's privilege, and REVOKE must still remove it.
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
    "create table t (id bigint not null primary key, v int)",
    "commit",
    "insert into t values (1, 10)",
    "create package pk as begin procedure p returns (r int); end",
    "create package body pk as begin procedure p returns (r int) as begin select v from t where id = 1 into :r; suspend; end end",
    "create package pk2 as begin procedure p returns (r int); end",
    "create package body pk2 as begin procedure p returns (r int) as begin select count(*) from t into :r; suspend; end end",
    "grant execute on package pk to u1",
    "grant execute on package pk2 to u1",
    "grant select on t to package pk",
    "commit",
]


def as_u1(db, sql):
    con = connect(str(db), user="U1")
    try:
        cur = con.cursor()
        cur.execute(sql)
        r = cur.fetchone()[0]
        con.commit()
        return str(r)
    except Exception as e:
        msg = " ".join(str(e).split())
        return "denied" if "no permission" in msg else msg[:90]
    finally:
        con.close()


def main():
    results = []
    with tempfile.TemporaryDirectory() as work:
        db = Path(work) / "t.fdb"
        own = create_database(str(db), user="SYSDBA")
        for sql in SETUP:
            own.commit() if sql == "commit" else own.execute_immediate(sql)
        results.append(("package-reads-before", as_u1(db, "select r from pk.p"), "10"))

        def ddl(sql):
            try:
                own.execute_immediate(sql)
                own.commit()
                return "ok"
            except Exception as e:
                return " ".join(str(e).split())[:90]

        results.append(("5558-column-grant", ddl("grant update (id) on t to test1"), "ok"))
        results.append(("package-reads-after-column-grant", as_u1(db, "select r from pk.p"), "10"))
        results.append(("grant-to-second-package", ddl("grant select on t to package pk2"), "ok"))
        results.append(("second-package-reads", as_u1(db, "select r from pk2.p"), "1"))
        results.append(("grant-to-user-after", ddl("grant select on t to u2"), "ok"))
        results.append(("first-package-still-reads", as_u1(db, "select r from pk.p"), "10"))
        results.append(("revoke-from-package", ddl("revoke select on t from package pk"), "ok"))
        results.append(("package-denied-after-revoke", as_u1(db, "select r from pk.p"), "denied"))
        results.append(("other-package-unaffected", as_u1(db, "select r from pk2.p"), "1"))
        results.append(("privileges-listed", str(own.cursor().execute(
            "select count(*) from rdb$user_privileges where rdb$relation_name = 'T' and rdb$user_type = 18").fetchone()[0]), "1"))
        own.close()

    failed = 0
    for name, got, want in results:
        ok = got == want
        failed += not ok
        print(f"{'ok  ' if ok else 'FAIL'} {name}: {got}" + ("" if ok else f" (want {want})"))
    print(f"{len(results) - failed}/{len(results)} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
