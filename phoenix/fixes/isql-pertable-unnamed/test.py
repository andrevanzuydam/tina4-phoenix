"""Tests isql's SET PER_TABLE_STATS rows for a table without a name, a declared local temporary table (#9103).

    uv run --project phoenix/bench python phoenix/fixes/isql-pertable-unnamed/test.py <engine root>

Uses the tree's own isql, embedded. Per-table statistics look relation names up in RDB$RELATIONS; a table
declared inside EXECUTE BLOCK isn't there, and for that row the counters were placed from an offset that
was never set, so they overwrote the name column ("6        1                   1  |"). The row shows the
relation id, then the counters in their columns. Exit code = failed cases.
"""
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
ENV = {k: v for k, v in os.environ.items() if k != "FIREBIRD_BOOT_BUILD"} | {"FIREBIRD": str(ROOT)}
ISQL = str(ROOT / "bin/isql")

SCRIPT = """set per_tab on;
set term !;
execute block returns (id bigint) as
  declare temporary table x_t (id bigint);
begin
  insert into x_t (id) values (1);
  insert into t (id) values (7);
  for select id from x_t into id do suspend;
end!
set term ;!
"""

HEAD = ["Natural", "Index", "Insert", "Update", "Delete", "Backout", "Purge", "Expunge"]


def row(out, first):
    for line in out.splitlines():
        cells = line.split("|")
        if len(cells) == 10 and first(cells[0].strip()):
            return cells[0].strip(), dict(zip(HEAD, (c.strip() for c in cells[1:9])))
    for line in out.splitlines():
        if line[:1].isdigit():
            return line.strip()[:40], None
    return None, None


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        db = Path(work) / "t.fdb"
        subprocess.run([ISQL, "-q", "-user", "SYSDBA"], input=f"create database '{db}';\ncreate table t (id int);\ncommit;\n",
                       capture_output=True, text=True, env=ENV)
        only = SCRIPT.replace("  insert into t (id) values (7);\n", "")
        out = subprocess.run([ISQL, "-q", "-user", "SYSDBA", str(db)], input=only, capture_output=True, text=True, env=ENV).stdout
        name, cols = row(out, lambda c: c.isdigit())
        cases = [("9103-unnamed-table-alone", cols is not None and cols["Natural"] == "1" and cols["Insert"] == "1",
                  f"name {name!r} cols {cols}")]
        out = subprocess.run([ISQL, "-q", "-user", "SYSDBA", str(db)], input=SCRIPT, capture_output=True, text=True, env=ENV).stdout
        name, cols = row(out, lambda c: c.isdigit())
        cases.append(("unnamed-after-named", cols is not None and cols["Natural"] == "1" and cols["Insert"] == "1",
                      f"name {name!r} cols {cols}"))
        name, cols = row(out, lambda c: c.endswith(".T"))
        cases.append(("named-table-row", cols is not None and cols["Insert"] == "1", f"name {name!r} cols {cols}"))
        for n, ok, detail in cases:
            failed += not ok
            print(f"{'ok  ' if ok else 'FAIL'} {n}: {detail}")
    print(f"{len(cases) - failed}/{len(cases)} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
