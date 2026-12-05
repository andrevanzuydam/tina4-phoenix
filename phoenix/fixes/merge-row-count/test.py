"""Tests for ROW_COUNT and the affected-rows count after MERGE (#4722).

    uv run --project phoenix/bench python phoenix/fixes/merge-row-count/test.py <engine root>

Embedded engine of the tree given. t1 holds ids 1-10, t2 holds ids 1-50. Each case runs one statement,
reads ROW_COUNT right after it inside an EXECUTE BLOCK, and also runs it as a plain statement and reads
the request's record counts (inserts + updates + deletes, as isql's "Records affected" does - the driver's
affected_rows picks one count by statement type, and a MERGE reports itself as an INSERT). Both must equal the
rows the statement changed. Exit code = failed cases.
"""
import os
import sys
import tempfile
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
os.environ["FIREBIRD"] = str(ROOT)
os.environ.pop("FIREBIRD_BOOT_BUILD", None)

from firebird.driver import create_database, driver_config  # noqa: E402
from firebird.driver.types import ReqInfoCode, StmtInfoCode  # noqa: E402

driver_config.fb_client_library.value = str(ROOT / "lib/libfbclient.dylib")

MATCH_UPDATE = "when matched then update set t.x = t.x + s.x"
NOT_MATCHED_INSERT = "when not matched then insert values (s.id, s.x)"

# name, statement, rows it changes
CASES = [
    # #4722 itself: 10 updated, 40 inserted
    ("4722-update-and-insert", f"merge into t1 t using t2 s on t.id = s.id {MATCH_UPDATE} {NOT_MATCHED_INSERT}", 50),
    ("insert-only", f"merge into t1 t using t2 s on t.id = s.id {NOT_MATCHED_INSERT}", 40),
    ("update-only", f"merge into t1 t using t2 s on t.id = s.id {MATCH_UPDATE}", 10),
    ("delete-and-insert", f"merge into t1 t using t2 s on t.id = s.id when matched then delete {NOT_MATCHED_INSERT}", 50),
    ("conditional-insert", f"merge into t1 t using t2 s on t.id = s.id when not matched and s.id <= 20 then insert values (s.id, s.x)", 10),
    ("two-inserts", f"merge into t1 t using t2 s on t.id = s.id when not matched and s.id <= 20 then insert values (s.id, s.x) "
                    f"when not matched then insert values (s.id, -s.x)", 40),
    ("insert-nothing", f"merge into t1 t using (select * from t2 where id <= 10) s on t.id = s.id {NOT_MATCHED_INSERT}", 0),
    ("by-source-delete", f"merge into t2 t using t1 s on t.id = s.id when not matched by source then delete", 40),
    ("returning-insert", f"merge into t1 t using (select * from t2 where id = 11) s on t.id = s.id {NOT_MATCHED_INSERT} returning t.id", 1),
    ("into-view", f"merge into v1 t using t2 s on t.id = s.id {MATCH_UPDATE} {NOT_MATCHED_INSERT}", 50),
    ("into-view-insert-only", f"merge into v1 t using t2 s on t.id = s.id {NOT_MATCHED_INSERT}", 40),
    # controls - plain statements, as before
    ("insert-select", "insert into t1 select id + 100, x from t2", 50),
    ("insert-values", "insert into t1 values (999, 1)", 1),
    ("update", "update t2 set x = 2 where id > 30", 20),
    ("delete", "delete from t2 where id > 45", 5),
    ("insert-select-view", "insert into v1 select id + 100, x from t2", 50),
    ("update-or-insert", "update or insert into t1 values (5, 1) matching (id)", 1),
]


def setup(con):
    con.execute_immediate("create table t1 (id int primary key, x int)")
    con.execute_immediate("create table t2 (id int primary key, x int)")
    con.execute_immediate("create view v1 as select id, x from t1")
    con.commit()


def fill(con):
    cur = con.cursor()
    cur.execute("delete from t1")
    cur.execute("delete from t2")
    cur.execute("insert into t1 select row_number() over (), 1 from rdb$types rows 10")
    cur.execute("insert into t2 select row_number() over (), 1 from rdb$types rows 50")
    con.commit()


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        con = create_database(str(Path(work) / "d.fdb"), user="SYSDBA")
        setup(con)
        for name, sql, want in CASES:
            fill(con)
            cur = con.cursor()
            into = " into :r" if "returning" in sql else ""
            decl = "declare r int; " if into else ""
            cur.execute(f"execute block returns (n int) as {decl}begin {sql}{into}; n = row_count; suspend; end")
            psql = cur.fetchone()[0]
            con.rollback()
            fill(con)
            cur = con.cursor()
            cur.execute(sql)
            if "returning" in sql:
                cur.fetchall()
            rows = cur._stmt.info.get_info(StmtInfoCode.RECORDS)
            client = sum(rows.get(c, 0) for c in (ReqInfoCode.INSERT_COUNT, ReqInfoCode.UPDATE_COUNT, ReqInfoCode.DELETE_COUNT))
            con.rollback()
            ok = psql == want and client == want
            failed += not ok
            print(f"{'PASS' if ok else 'FAIL'}  {name:<24} row_count {psql}, records {client}" + ("" if ok else f"   (expected {want})"))
        con.drop_database()
    print(f"{len(CASES) - failed} passed, {failed} failed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
