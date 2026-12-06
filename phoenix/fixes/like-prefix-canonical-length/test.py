"""Tests LIKE without wildcards on a UTF8 column from a single-byte connection (#8359).

    uv run --project phoenix/bench python phoenix/fixes/like-prefix-canonical-length/test.py <engine root>

Uses the tree's own isql, embedded, a UTF8 database. The optimizer turns `c LIKE 'Ават'` into an extra
STARTING WITH; it sized the pattern's canonical buffer from the byte length and walked all of it, so with
two or more characters that take several bytes in UTF8 and no wildcard to stop at, it read past the last
character: "string right truncation, expected length 0, actual 1". Exit code = failed cases.
"""
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
ENV = {k: v for k, v in os.environ.items() if k not in ("FIREBIRD_BOOT_BUILD", "LANG", "LC_ALL")} | {"FIREBIRD": str(ROOT), "LC_ALL": "C"}
ISQL = str(ROOT / "bin/isql")

SETUP = """
create table t (id bigint not null primary key, name_utf8 varchar(50), name_win1251 varchar(50) character set win1251);
create table ti (id bigint not null primary key, name_utf8 varchar(50));
create index ti_name on ti (name_utf8);
insert into t values (1, 'abc', 'abc');
insert into t values (2, 'Ават', 'Ават');
insert into t values (3, 'Ав%т', 'Ав%т');
insert into ti select id, name_utf8 from t;
commit;
"""

CASES = [
    ("8359-exact-cyrillic", "win1251", "select count(*) r from t where name_utf8 like 'Ават'", "1"),
    ("two-cyrillic-no-match", "win1251", "select count(*) r from t where name_utf8 like 'Ав'", "0"),
    ("indexed-column", "win1251", "select count(*) r from ti where name_utf8 like 'Ават'", "1"),
    ("escaped-percent", "win1251", "select count(*) r from t where name_utf8 like 'Ав\\%т' escape '\\'", "1"),
    # unchanged
    ("with-wildcard", "win1251", "select count(*) r from t where name_utf8 like 'Ава%'", "1"),
    ("win1251-column", "win1251", "select count(*) r from t where name_win1251 like 'Ават'", "1"),
    ("ascii", "win1251", "select count(*) r from t where name_utf8 like 'abc'", "1"),
    ("utf8-connection", "utf8", "select count(*) r from t where name_utf8 like 'Ават'", "1"),
]
CODEC = {"win1251": "cp1251", "utf8": "utf-8"}


def isql(cs, script, db=None):
    r = subprocess.run([ISQL, "-q", "-user", "SYSDBA", "-ch", cs] + ([str(db)] if db else []), input=script.encode(CODEC[cs]),
                       capture_output=True, env=ENV)
    return r.stdout.decode(CODEC[cs], "replace"), r.stderr.decode(CODEC[cs], "replace")


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        db = Path(work) / "t.fdb"
        _, err = isql("utf8", f"create database '{db}' default character set utf8;\n{SETUP}")
        if err.strip():
            print("setup failed:", err)
            return 99
        for name, cs, query, want in CASES:
            out, err = isql(cs, f"set list on;\n{query};\n", db)
            m = re.search(r"^R\s+(\S+)", out, re.M)
            got = m.group(1) if m else " ".join(err.split())[:90]
            ok = got == want
            failed += not ok
            print(f"{'ok  ' if ok else 'FAIL'} {name}: {got}" + ("" if ok else f" (want {want})"))
    print(f"{len(CASES) - failed}/{len(CASES)} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
