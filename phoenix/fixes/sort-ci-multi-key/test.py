"""Tests ORDER BY on several keys whose first ones are case or accent insensitive (#6196).

    uv run --project phoenix/bench python phoenix/fixes/sort-ci-multi-key/test.py <engine root>

Uses the tree's own isql, embedded, one UTF8 database. `order by f2 collate unicode_ci, f1` sorted 'a' and
'A' apart (the sort key keeps case), so F1 never decided between them: a1, a3, A2 instead of a1, A2, a3.
A sort key followed by another key now uses the collation's comparison key; the last key still sorts the
full way, so a one-column ORDER BY keeps its order. Exit code = failed cases.
"""
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
ENV = {k: v for k, v in os.environ.items() if k not in ("FIREBIRD_BOOT_BUILD", "LANG", "LC_ALL")} | {"FIREBIRD": str(ROOT), "LC_ALL": "en_US.UTF-8"}
ISQL = str(ROOT / "bin/isql")

SETUP = """
create table a (f1 integer not null primary key, f2 varchar(10) character set utf8 not null, f3 varchar(10) character set utf8);
insert into a values (1, 'a', 'x');
insert into a values (2, 'A', 'y');
insert into a values (3, 'a', 'y');
insert into a values (4, 'é', 'x');
insert into a values (5, 'e', 'z');
insert into a values (6, 'E', 'x');
create table w (f1 integer, f2 varchar(10) character set win1252 collate pxw_intl, f3 int);
insert into w values (1, 'a', 1);
insert into w values (2, 'A', 0);
insert into w values (3, 'a', 2);
commit;
"""


def q(order, src="a", cols="f2 || f1"):
    return f"select cast(list({cols}, ',') as varchar(100)) r from (select * from {src} order by {order})"


CASES = [
    ("6196-ci-then-id", q("f2 collate unicode_ci, f1", "(select * from a where f2 in ('a', 'A'))"), "a1,A2,a3"),
    ("6196-ci-ai-then-id", q("f2 collate unicode_ci_ai, f1", "(select * from a where f2 in ('a', 'A'))"), "a1,A2,a3"),
    ("ci-ai-accents-then-id", q("f2 collate unicode_ci_ai, f1", "(select * from a where f2 in ('e', 'é', 'E'))"), "é4,e5,E6"),
    ("ci-then-id-desc", q("f2 collate unicode_ci, f1 desc", "(select * from a where f2 in ('a', 'A'))"), "a3,A2,a1"),
    ("ci-then-other-text", q("f2 collate unicode_ci, f3 collate unicode_ci, f1", "(select * from a where f2 in ('a', 'A'))", "f2 || f3 || f1"), "ax1,Ay2,ay3"),
    ("three-keys-ci-middle", q("f3, f2 collate unicode_ci, f1", "(select * from a where f2 in ('a', 'A'))", "f3 || f2 || f1"), "xa1,yA2,ya3"),
    # one key: the full order as before
    ("one-key-ci", q("f2 collate unicode_ci", "(select * from a where f2 in ('a', 'A'))", "f2"), "a,a,A"),
    ("one-key-unicode", q("f2 collate unicode, f1", "(select * from a where f2 in ('a', 'A'))"), "a1,a3,A2"),
    # distinct and group by as before
    ("distinct-ci", "select count(*) r from (select distinct f2 collate unicode_ci as k from a where f2 in ('a', 'A'))", "1"),
    ("group-by-ci", "select count(*) r from (select f2 collate unicode_ci as k, count(*) as n from a where f2 in ('a', 'A') group by 1)", "1"),
]


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        db = Path(work) / "t.fdb"
        run = subprocess.run([ISQL, "-q", "-user", "SYSDBA", "-ch", "utf8"], input=f"create database '{db}' default character set utf8;\n{SETUP}",
                             capture_output=True, text=True, env=ENV)
        if run.stderr.strip():
            print("setup failed:", run.stderr)
            return 99
        for name, query, want in CASES:
            out = subprocess.run([ISQL, "-q", "-user", "SYSDBA", "-ch", "utf8", str(db)], input=f"set list on;\n{query};\n",
                                 capture_output=True, text=True, env=ENV)
            m = re.search(r"^R\s+(.*?)\s*$", out.stdout, re.M)
            got = m.group(1) if m else " ".join(out.stderr.split())[:100]
            ok = got == want
            failed += not ok
            print(f"{'ok  ' if ok else 'FAIL'} {name}: {got}" + ("" if ok else f" (want {want})"))
    print(f"{len(CASES) - failed}/{len(CASES)} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
