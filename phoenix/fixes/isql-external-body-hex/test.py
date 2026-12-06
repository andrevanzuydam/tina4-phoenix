"""Tests that `isql -x` writes an external routine's body so the script replays it unchanged (#6535).

    uv run --project phoenix/bench python phoenix/fixes/isql-external-body-hex/test.py <engine root>

Uses the tree's own isql, embedded. `... engine udr as x'000100'` came out as `AS ''`: the body was printed
as a C string and stopped at the first zero byte. A body with control bytes is now written as x'...',
plain text keeps the quoted form. Each case extracts the database, replays the script into a new one, and
compares the stored bodies byte for byte. Exit code = failed cases.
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
create procedure p_hex (start_n integer not null, end_n integer not null) returns (n integer not null)
  external name 'udrcpp_example!gen_rows' engine udr as x'000100';
create procedure p_text (start_n integer not null, end_n integer not null) returns (n integer not null)
  external name 'udrcpp_example!gen_rows' engine udr as 'it''s text';
create procedure p_none (start_n integer not null, end_n integer not null) returns (n integer not null)
  external name 'udrcpp_example!gen_rows' engine udr;
create function f_hex (n integer) returns integer external name 'udrcpp_example!sum_args' engine udr as x'410A00';
create table t (id int);
create trigger t_hex before insert on t external name 'udrcpp_example!replicate' engine udr as x'0102';
commit;
"""

BODIES = """
set list on;
select trim(rdb$procedure_name) n, coalesce(hex_encode(cast(rdb$procedure_source as varbinary(100))), '(null)') b
  from rdb$procedures where rdb$procedure_name starting 'P_' order by 1;
select trim(rdb$function_name) n, coalesce(hex_encode(cast(rdb$function_source as varbinary(100))), '(null)') b
  from rdb$functions where rdb$function_name starting 'F_';
select trim(rdb$trigger_name) n, coalesce(hex_encode(cast(rdb$trigger_source as varbinary(100))), '(null)') b
  from rdb$triggers where rdb$trigger_name = 'T_HEX';
"""


def isql(args, script=""):
    return subprocess.run([ISQL, "-q", "-user", "SYSDBA"] + args, input=script, capture_output=True, text=True, env=ENV)


def bodies(db):
    out = isql([str(db)], BODIES).stdout
    return dict(re.findall(r"^N\s+(\S+)\s*\nB\s+(\S+)", out, re.M))


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        src, copy = Path(work) / "src.fdb", Path(work) / "copy.fdb"
        run = isql([], f"create database '{src}';\n{SETUP}")
        if run.stderr.strip():
            print("setup failed:", run.stderr)
            return 99
        script = isql(["-x", str(src)]).stdout
        replay = isql([], f"create database '{copy}';\n{script}\ncommit;\n")
        want, got = bodies(src), bodies(copy)
        for name in ("P_HEX", "P_TEXT", "P_NONE", "F_HEX", "T_HEX"):
            ok = name in want and got.get(name) == want[name]
            failed += not ok
            print(f"{'ok  ' if ok else 'FAIL'} {name}: {want.get(name)} -> {got.get(name)}")
        ok = not replay.stderr.strip()
        failed += not ok
        print(f"{'ok  ' if ok else 'FAIL'} script-replays: {' '.join(replay.stderr.split())[:100] or 'no errors'}")
        lines = [l for l in script.splitlines() if l.startswith("AS ")]
        print("   extracted:", lines)
    print(f"{6 - failed}/6 passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
