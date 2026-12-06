"""Tests that isql -x keeps the collation of computed columns (#6382).

    uv run --project phoenix/bench python phoenix/fixes/isql-computed-collation/test.py <engine root>

Builds a schema, extracts it with `isql -x`, replays it on a new database and compares each column's
collation id. The final `ALTER ... TYPE ... COMPUTED BY` lines printed the character set only, so computed
columns came back with the default collation. Exit code = failed cases.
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

SCHEMA = """
create table acc (id int,
  name varchar(20) character set win1252 collate win_ptbr,
  cname computed by (name collate win_ptbr),
  cup varchar(20) character set win1252 collate win_ptbr computed by (upper(name)),
  cu8 varchar(20) character set utf8 collate unicode_ci computed by (cast(name as varchar(20) character set utf8)),
  cplain computed by (upper(name)),
  cint computed by (id + 1));
create table operations (id int not null, doctype int, opertype int not null);
commit;
alter table operations add dockind computed by (decode(doctype, -1, 1 - opertype, doctype));
commit;
"""
QUERY = ("set list on;\nselect trim(rf.rdb$field_name) || ':' || coalesce(rf.rdb$collation_id, fl.rdb$collation_id, -1) r "
         "from rdb$relation_fields rf join rdb$fields fl on fl.rdb$field_name = rf.rdb$field_source "
         "where rf.rdb$relation_name in ('ACC', 'OPERATIONS') order by rf.rdb$relation_name, rf.rdb$field_name;\n")


def isql(args, script=""):
    return subprocess.run([ISQL, "-q", "-user", "SYSDBA"] + args, input=script, capture_output=True, text=True, env=ENV)


def collations(db):
    # a numeric column has no collation: NULL and 0 are the same there
    return [v.replace(":-1", ":0") for v in re.findall(r"^R\s+(\S+)", isql([str(db)], QUERY).stdout, re.M)]


def main():
    with tempfile.TemporaryDirectory() as work:
        src, dst = Path(work) / "s.fdb", Path(work) / "d.fdb"
        isql([], f"create database '{src}' default character set utf8;\n{SCHEMA}")
        dump = isql(["-x", str(src)]).stdout
        replay = isql([], f"create database '{dst}' default character set utf8;\n" +
                      "\n".join(l for l in dump.splitlines() if "CREATE DATABASE" not in l))
        before, after = collations(src), collations(dst)
    failed = 0
    if replay.stderr.strip():
        print("FAIL replay:", " ".join(replay.stderr.split())[:120])
        failed += 1
    for b, a in zip(before, after):
        ok = a == b
        failed += not ok
        print(f"{'ok  ' if ok else 'FAIL'} {b}" + ("" if ok else f" (copy: {a})"))
    total = len(before) + 1
    print(f"{total - failed}/{total} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
