"""Tests aggregates with DISTINCT over a multi-byte CHAR(N) column (#8811).

    uv run --project phoenix/bench python phoenix/fixes/list-distinct-char-padding/test.py <engine root>

Uses the tree's own isql, embedded, UTF8 connection. DISTINCT puts the values through a sort and reads them
back with the column's byte length: a UTF8 CHAR(7) value came back as 28 characters ('ab' and 26 spaces),
so `list(distinct u)` of 'ab' and 'cd' was 57 characters long instead of 15. Values are cut to their
characters now, as a value read from a record is. Exit code = failed cases.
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
create table test (a char(7) character set win1250, u char(7) character set utf8, v varchar(7) character set utf8);
insert into test values ('ab', 'ab', 'ab');
insert into test values ('cd', 'cd', 'cd');
insert into test values ('ab', 'ab', 'ab');
commit;
"""

CASES = [
    ("8811-list-distinct-utf8-char", "char_length(list(distinct u))", "15"),
    ("listagg-distinct-utf8-char", "char_length(listagg(distinct u, ',') within group (order by u))", "15"),
    ("max-distinct-utf8-char", "char_length(max(distinct u))", "7"),
    ("min-distinct-utf8-char-value", "'[' || min(distinct u) || ']'", "[ab     ]"),
    # unchanged
    ("list-utf8-char", "char_length(list(u))", "23"),
    ("list-distinct-win1250-char", "char_length(list(distinct a))", "15"),
    ("list-distinct-utf8-varchar", "char_length(list(distinct v))", "5"),
    ("count-distinct", "count(distinct u)", "2"),
]


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        db = Path(work) / "t.fdb"
        run = subprocess.run([ISQL, "-q", "-user", "SYSDBA", "-ch", "utf8"], input=f"create database '{db}';\n{SETUP}",
                             capture_output=True, text=True, env=ENV)
        if run.stderr.strip():
            print("setup failed:", run.stderr)
            return 99
        for name, expr, want in CASES:
            out = subprocess.run([ISQL, "-q", "-user", "SYSDBA", "-ch", "utf8", str(db)],
                                 input=f"set list on;\nselect cast({expr} as varchar(100)) r from test;\n", capture_output=True, text=True, env=ENV)
            m = re.search(r"^R\s+(.*?)\s*$", out.stdout, re.M)
            got = m.group(1) if m else " ".join(out.stderr.split())[:80]
            ok = got == want
            failed += not ok
            print(f"{'ok  ' if ok else 'FAIL'} {name}: {got}" + ("" if ok else f" (want {want})"))
    print(f"{len(CASES) - failed}/{len(CASES)} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
