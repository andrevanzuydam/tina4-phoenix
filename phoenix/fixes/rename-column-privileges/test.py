"""Tests for column privileges when the column is renamed (#5775).

    uv run --project phoenix/bench python phoenix/fixes/rename-column-privileges/test.py <engine root>

Embedded, one process, plus the tree's isql for `isql -x`. `alter table t alter c1 to c2` left
RDB$USER_PRIVILEGES naming C1: isql -x then wrote GRANT UPDATE (C1), which fails on replay, and the next GRANT
on the table rebuilt C2's ACL without the privilege. Exit code = failed cases.
"""
import os
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
os.environ["FIREBIRD"] = str(ROOT)
os.environ.pop("FIREBIRD_BOOT_BUILD", None)
ISQL = str(ROOT / "bin/isql")

from firebird.driver import connect, create_database, driver_config  # noqa: E402

driver_config.fb_client_library.value = str(ROOT / "lib/libfbclient.dylib")

SETUP = [
    "create table t (id int, c1 int, other int)",
    "create table t_same (c1 int)",
    "create table p (k int not null primary key, x int)",
    "create table r (rk int)",
    "commit",
    "insert into t values (1, 1, 1)",
    "insert into t_same values (1)",
    "grant select on t to u1",
    "grant update (c1) on t to u1",
    "grant update (other) on t to u1",
    "grant update (c1) on t_same to u1",
    "grant references (x) on p to u1",
    "commit",
    "alter table t alter c1 to c2",
    "alter table p alter x to x2",
    "commit",
]


def run_as(db, user, sql):
    con = connect(str(db), user=user)
    try:
        con.execute_immediate(sql)
        con.commit()
        return "ok"
    except Exception as e:
        return "denied" if "no permission" in str(e) else " ".join(str(e).split())[:80]
    finally:
        con.close()


def main():
    results = []
    with tempfile.TemporaryDirectory() as work:
        db = Path(work) / "t.fdb"
        own = create_database(str(db), user="SYSDBA")
        for s in SETUP:
            own.commit() if s == "commit" else own.execute_immediate(s)

        def priv(rel):
            cur = own.cursor()
            cur.execute("select list(trim(rdb$field_name), ',') from (select rdb$field_name from rdb$user_privileges "
                        f"where rdb$relation_name = '{rel}' and rdb$user = 'U1' and rdb$field_name is not null order by 1)")
            v = cur.fetchone()[0]
            own.commit()
            return str(v)

        results.append(("5775-privilege-row-renamed", priv("T"), "C2,OTHER"))
        results.append(("references-renamed", priv("P"), "X2"))
        results.append(("same-name-other-table-kept", priv("T_SAME"), "C1"))
        results.append(("update-renamed-column", run_as(db, "U1", "update t set c2 = 5"), "ok"))
        own.execute_immediate("alter table t add c1 int")
        own.execute_immediate("grant select on t to u2")
        own.commit()
        results.append(("new-c1-not-granted", run_as(db, "U1", "update t set c1 = 7"), "denied"))
        results.append(("still-granted-after-next-grant", run_as(db, "U1", "update t set c2 = 6"), "ok"))
        results.append(("other-column-still-granted", run_as(db, "U1", "update t set other = 6"), "ok"))

        own.close()
        # isql -x of the database replays without errors and keeps U1's privilege on C2
        dump = subprocess.run([ISQL, "-x", "-user", "SYSDBA", str(db)], capture_output=True, text=True).stdout
        db2 = Path(work) / "t2.fdb"
        script = f"create database '{db2}' user sysdba;\n" + "\n".join(l for l in dump.splitlines() if "CREATE DATABASE" not in l)
        replay = subprocess.run([ISQL, "-q", "-user", "SYSDBA"], input=script, capture_output=True, text=True)
        results.append(("isql-x-replays", " ".join(replay.stderr.split())[:90] or "ok", "ok"))
        results.append(("replayed-privilege-works", run_as(db2, "U1", "update t set c2 = 8") if db2.exists() else "no db", "ok"))

        own = connect(str(db), user="SYSDBA")
        own.execute_immediate("revoke update (c2) on t from u1")
        own.commit()
        own.close()
        results.append(("revoke-by-new-name", run_as(db, "U1", "update t set c2 = 9"), "denied"))

    failed = 0
    for name, got, want in results:
        ok = got == want
        failed += not ok
        print(f"{'ok  ' if ok else 'FAIL'} {name}: {got}" + ("" if ok else f" (want {want})"))
    print(f"{len(results) - failed}/{len(results)} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
