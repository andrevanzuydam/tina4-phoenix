"""Tests for an accent insensitive narrow collation with expansions: =, GROUP BY, DISTINCT, keys (#4388).

    uv run --project phoenix/bench python phoenix/fixes/ci-ai-expansion-compare/test.py <engine root>

Uses the tree's own isql, embedded, a WIN1252 database and connection (the script is sent as CP1252).
With PXW_INTL CASE INSENSITIVE ACCENT INSENSITIVE the index key of U-umlaut equals the key of UE; the
comparison must agree, so =, GROUP BY, DISTINCT and unique keys give one answer. Sensitive collations,
where the secondary level tells them apart, stay as they were. Exit code = failed cases.
"""
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
ENV = {k: v for k, v in os.environ.items() if k not in ("FIREBIRD_BOOT_BUILD", "LANG", "LC_ALL", "LC_CTYPE")} | {"FIREBIRD": str(ROOT), "LC_ALL": "C"}  # a UTF-8 locale makes isql drop CP1252 bytes
ISQL = str(ROOT / "bin/isql")

SETUP = """
create collation ci_ai for win1252 from pxw_intl case insensitive accent insensitive;
create collation ci for win1252 from pxw_intl case insensitive;
create table ort (ort varchar(100) character set win1252 collate ci_ai);
create table ort_ci (ort varchar(100) character set win1252 collate ci);
commit;
insert into ort values ('MÜNCHENBUCHSEE');
insert into ort values ('MUNCHENBUCHSEE');
insert into ort values ('MUENCHENBUCHSEE');
insert into ort_ci select ort from ort;
commit;
"""


def eq(a, b, coll):
    return (f"select iif(_win1252 '{a}' collate {coll} = _win1252 '{b}' collate {coll}, 'eq', 'ne') r "
            "from rdb$database;")


CASES = [
    # the comparison agrees with the key under CI_AI
    ("ue-eq-ci-ai", eq("Ü", "UE", "ci_ai"), "eq"),
    ("ue-lower-eq-ci-ai", eq("ü", "ue", "ci_ai"), "eq"),
    ("ae-eq-ci-ai", eq("Ä", "AE", "ci_ai"), "eq"),
    ("oe-eq-ci-ai", eq("Ö", "OE", "ci_ai"), "eq"),
    ("u-ne-ue-ci-ai", eq("U", "UE", "ci_ai"), "ne"),
    ("distinct", "select count(distinct ort) r from ort;", "2"),
    ("group-by", "select count(*) r from (select ort from ort group by ort);", "2"),
    ("equal-rows-per-row", "select cast(list(c, ',') as varchar(50)) r from (select (select count(*) from ort o2 where o2.ort = o1.ort) c from ort o1 order by o1.ort);", None),
    ("min-equals-max-in-group", "select count(*) r from (select ort, min(ort) mi, max(ort) ma from ort group by ort) where mi = ma;", "2"),
    ("unique-index-refuses", "create unique index ort_u on ort (ort);", "!duplicate"),
    ("pk-refuses-insert", "create table pk (s varchar(20) character set win1252 collate ci_ai primary key);\ncommit;\n"
     "insert into pk values ('MÜNCHEN');\ninsert into pk values ('MUENCHEN');", "!violation of PRIMARY"),
    ("pk-rebuild-works", "create table pk2 (s varchar(20) character set win1252 collate ci_ai not null);\ncommit;\n"
     "insert into pk2 values ('MÜNCHEN');\ninsert into pk2 values ('MUNCHEN');\ncommit;\n"
     "alter table pk2 add constraint pk2_pk primary key (s);\ncommit;\nselect count(*) r from pk2;", "2"),
    ("where-uses-index", "create index ort_i on ort (ort);\ncommit;\nselect count(*) r from ort where ort = 'MÜNCHENBUCHSEE';", "2"),
    # sensitive collations as before
    ("ue-ne-ci", eq("Ü", "UE", "ci"), "ne"),
    ("ue-ne-pxw-intl", eq("Ü", "UE", "pxw_intl"), "ne"),
    ("distinct-ci", "select count(distinct ort) r from ort_ci;", "3"),
    ("unique-index-ci-works", "create unique index ort_ci_u on ort_ci (ort);\ncommit;\nselect count(*) r from ort_ci;", "3"),
    ("case-still-ignored", eq("münchen", "MÜNCHEN", "ci_ai"), "eq"),
    ("accent-still-ignored", eq("é", "E", "ci_ai"), "eq"),
]


def isql(script, db=None):
    args = [ISQL, "-q", "-user", "SYSDBA", "-ch", "win1252"] + ([str(db)] if db else [])
    run = subprocess.run(args, input=script.encode("cp1252"), capture_output=True, env=ENV)
    return run.stdout.decode("cp1252"), run.stderr.decode("cp1252")


def main():
    failed = 0
    for name, script, want in CASES:
        with tempfile.TemporaryDirectory() as work:
            db = Path(work) / "t.fdb"
            _, err = isql(f"create database '{db}' default character set win1252;\n{SETUP}")
            if err.strip():
                print("setup failed:", err)
                return 99
            out, err = isql(f"set list on;\n{script}\n", db)
            err = " ".join(err.split())
            if want is None:
                # every row's count of equal rows must match its group's size in GROUP BY
                m = re.search(r"^R\s+(.*?)\s*$", out, re.M)
                got = m.group(1) if m else err[:100]
                groups, _ = isql("set list on;\nselect cast(list(c, ',') as varchar(50)) r from (select o1.ort, (select count(*) from ort o3 where o3.ort = g.ort) c from ort o1 join (select ort from ort group by ort) g on g.ort = o1.ort order by o1.ort);\n", db)
                m2 = re.search(r"^R\s+(.*?)\s*$", groups, re.M)
                ok = m2 is not None and got == m2.group(1) and sorted(got.split(",")) == ["1", "2", "2"]
                print(f"{'ok  ' if ok else 'FAIL'} {name}: {got}" + ("" if ok else " (want 2,1,2 in some order, same as by group)"))
            elif want.startswith("!"):
                ok = want[1:] in err
                print(f"{'ok  ' if ok else 'FAIL'} {name}: {err[:100] or 'accepted'}" + ("" if ok else f" (want '{want[1:]}')"))
            else:
                m = re.search(r"^R\s+(.*?)\s*$", out, re.M)
                got = m.group(1) if m else (err[:100] or "(no row)")
                ok = got == want
                print(f"{'ok  ' if ok else 'FAIL'} {name}: {got}" + ("" if ok else f" (want {want})"))
            failed += not ok
    print(f"{len(CASES) - failed}/{len(CASES)} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
