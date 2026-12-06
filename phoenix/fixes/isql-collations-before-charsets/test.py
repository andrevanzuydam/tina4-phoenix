"""Tests that `isql -x` creates collations before the ALTER CHARACTER SET that names them (#7315).

    uv run --project phoenix/bench python phoenix/fixes/isql-collations-before-charsets/test.py <engine root>

Uses the tree's own isql, embedded. With a user collation set as a character set's default, the
script wrote `ALTER CHARACTER SET ... SET DEFAULT COLLATION PUBLIC.BPS` before `CREATE COLLATION
PUBLIC.BPS`, and the replay failed: "COLLATION BPS ... is not defined". Each case extracts, replays the
script into a new database with the same default character set, and compares the default collations.
Exit code = failed cases.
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

SETUP = """
create collation bps for iso8859_1 from external ('DE_DE') pad space case insensitive 'SPECIALS-FIRST=1';
alter character set iso8859_1 set default collation public.bps;
create collation w_ci for win1252 from pxw_intl case insensitive;
alter character set win1252 set default collation public.w_ci;
create collation u_alone for utf8 from unicode case insensitive;
create table t (a varchar(10), b varchar(10) character set win1252, c varchar(10) character set utf8 collate u_alone);
commit;
"""

CHECK = """
set list on;
select trim(cs.rdb$character_set_name) || '=' || trim(cs.rdb$default_collate_name) d from rdb$character_sets cs
  where cs.rdb$character_set_name in ('ISO8859_1', 'WIN1252') order by 1;
select count(*) coll from rdb$collations where rdb$system_flag is distinct from 1;
"""


def isql(args, script=""):
    return subprocess.run([ISQL, "-q", "-user", "SYSDBA"] + args, input=script, capture_output=True, text=True, env=ENV)


def state(db):
    out = isql([str(db)], CHECK).stdout
    return re.findall(r"^D\s+(\S+)", out, re.M), re.search(r"^COLL\s+(\d+)", out, re.M).group(1)


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        src, copy = Path(work) / "src.fdb", Path(work) / "copy.fdb"
        run = isql([], f"create database '{src}' default character set iso8859_1;\n{SETUP}")
        if run.stderr.strip():
            print("setup failed:", run.stderr)
            return 99
        script = isql(["-x", str(src)]).stdout
        body = "\n".join(l for l in script.splitlines() if "CREATE DATABASE" not in l)
        replay = isql([], f"create database '{copy}' default character set iso8859_1;\n{body}\ncommit;\n")
        want, got = state(src), state(copy)
        cases = [
            ("7315-script-replays", not replay.stderr.strip(), " ".join(replay.stderr.split())[:110] or "no errors"),
            ("default-collations-kept", got[0] == want[0], f"{want[0]} -> {got[0]}"),
            ("user-collations-kept", got[1] == want[1], f"{want[1]} -> {got[1]}"),
        ]
        order = [l.split()[0] + " " + l.split()[1] for l in script.splitlines() if l.startswith(("ALTER CHARACTER SET", "CREATE COLLATION"))]
        for name, ok, detail in cases:
            failed += not ok
            print(f"{'ok  ' if ok else 'FAIL'} {name}: {detail}")
        print("   order:", order)
    print(f"{len(cases) - failed}/{len(cases)} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
