"""Tests for DB_KEY lookups through a concatenation (#4852).

    uv run --project phoenix/bench python phoenix/fixes/dbkey-concatenation/test.py <engine root>

Embedded engine of the tree given. Tables k (ids 1-3) and k2 (ids 1-3), a view vj joining them (its DB_KEY is
16 bytes). Each case counts the rows a condition finds, as written (the optimizer may look the row
up by DB_KEY) and wrapped in IIF (no lookup possible, every row checked). Both must equal the expected count.
Exit code = failed cases.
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

FF = "x'FFFFFFFFFFFFFFFF'"
K1 = "(select rdb$db_key from k where id = 1)"
K2 = "(select rdb$db_key from k where id = 2)"
J1 = "(select rdb$db_key from k2 where id = 1)"
V1 = "(select rdb$db_key from vj where a = 1)"

# name, from, condition, rows it must find
CASES = [
    # #4852 itself: the issue's statements on rdb$database find nothing, as they should
    ("4852-literal-after", "rdb$database", f"rdb$db_key || {FF} = x'0000000000000000'", 0),
    ("4852-twice", "rdb$database", "rdb$db_key || rdb$db_key = x'0000000000000000'", 0),
    # a concatenation that does match a row
    ("literal-after", "k", f"rdb$db_key || {FF} = {K1} || {FF}", 1),
    ("literal-before", "k", f"{FF} || rdb$db_key = {FF} || {K1}", 1),
    ("empty-literal", "k", f"rdb$db_key || '' = {K1}", 1),
    ("same-key-twice", "k", f"rdb$db_key || rdb$db_key = {K1} || {K1}", 1),
    ("same-key-two-values", "k", f"rdb$db_key || rdb$db_key = {K1} || {K2}", 0),
    ("join-concatenated", "k join k2 on k2.id = k.id", f"k.rdb$db_key || k2.rdb$db_key = {K1} || {J1}", 1),
    ("join-reversed", "k join k2 on k2.id = k.id", f"k2.rdb$db_key || k.rdb$db_key = {J1} || {K1}", 1),
    ("join-in-list", "k join k2 on k2.id = k.id", f"k.rdb$db_key || k2.rdb$db_key in ({K1} || {J1}, x'00')", 1),
    ("join-range", "k join k2 on k2.id = k.id", f"k2.rdb$db_key || k.rdb$db_key >= {J1} || {K1}", 3),
    ("join-short-value", "k join k2 on k2.id = k.id", f"k.rdb$db_key || k2.rdb$db_key = {K1}", 0),
    # controls - plain DB_KEY lookups, as before
    ("plain", "k", f"rdb$db_key = {K1}", 1),
    ("plain-in", "k", f"rdb$db_key in ({K1}, {K2})", 2),
    ("plain-range", "k", f"rdb$db_key > {K1}", 2),
    ("plain-wrong-length", "k", f"rdb$db_key = {K1} || {FF}", 0),
    ("view", "vj", f"rdb$db_key = {V1}", 1),
    # values padded with zero bytes: review r1 thought these compare equal (OCTETS pads with \0);
    # measured on master, they don't, even with every row checked - so both must find 0
    ("octets-padded-concat", "k join k2 on k2.id = k.id cross join ko", "k.rdb$db_key || k2.rdb$db_key = ko.c20", 0),
    ("octets-padded-plain", "k cross join ko", "k.rdb$db_key = ko.c10", 0),
]

# name, statement, whether its plan may look rdb$database / k up by DB_KEY ("INDEX ()")
PLANS = [
    ("4852-plain", "select * from rdb$database where rdb$db_key = x'0000000000000000'", True),
    ("4852-empty-literal", "select * from rdb$database where rdb$db_key || '' = x'0000000000000000'", False),
    ("4852-literal-after", f"select * from rdb$database where rdb$db_key || {FF} = x'0000000000000000'", False),
    ("4852-twice", "select * from rdb$database where rdb$db_key || rdb$db_key = x'0000000000000000'", False),
    ("join-concatenated", f"select * from k join k2 on k2.id = k.id where k.rdb$db_key || k2.rdb$db_key = {K1} || {J1}", False),
    ("plain-in", f"select * from k where rdb$db_key in ({K1}, {K2})", True),
]


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        con = create_database(str(Path(work) / "d.fdb"), user="SYSDBA")
        for ddl in ["create table k (id int)", "create table k2 (id int)",
                    "create view vj as select k.id a, k2.id b from k join k2 on k2.id = k.id",
                    "create table ko (c20 char(20) character set octets, c10 char(10) character set octets)"]:
            con.execute_immediate(ddl)
        con.commit()
        cur = con.cursor()
        for i in (1, 2, 3):
            cur.execute("insert into k values (?)", (i,))
            cur.execute("insert into k2 values (?)", (i,))
        con.commit()
        cur.execute(f"insert into ko select {K1} || {J1}, {K1} from rdb$database")
        con.commit()
        for name, source, cond, want in CASES:
            got = []
            for where in (cond, f"iif({cond}, true, false)"):
                try:
                    cur.execute(f"select count(*) from {source} where {where}")
                    got.append(cur.fetchone()[0])
                except Exception as e:
                    got.append("error: " + str(e).splitlines()[-1][:60])
            ok = got == [want, want]
            failed += not ok
            print(f"{'PASS' if ok else 'FAIL'}  {name:<22} as written {got[0]}, every row checked {got[1]}"
                  + ("" if ok else f"   (expected {want})"))
        for name, sql, lookup in PLANS:
            plan = cur.prepare(sql).plan.replace("\n", " ")
            ok = ("INDEX ()" in plan) == lookup
            failed += not ok
            print(f"{'PASS' if ok else 'FAIL'}  plan {name:<17} {plan}"
                  + ("" if ok else f"   (expected {'a' if lookup else 'no'} DB_KEY lookup)"))
        con.drop_database()
    print(f"{len(CASES) + len(PLANS) - failed} passed, {failed} failed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
