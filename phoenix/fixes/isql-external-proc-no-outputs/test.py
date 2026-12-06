"""Tests `isql -x` with an external procedure that has no output parameters (#7699).

    uv run --project phoenix/bench python phoenix/fixes/isql-external-proc-no-outputs/test.py <engine root>

Uses the tree's own isql, embedded. An external procedure is stored as selectable (RDB$PROCEDURE_TYPE 1)
even without outputs, and the script's header for it was `AS BEGIN SUSPEND; END`, which can't be created
without outputs; the replay failed. The header now uses EXIT when there are no outputs. Each case extracts,
replays, and compares the procedures' types, outputs and engines. Exit code = failed cases.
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
create procedure ext_no_out (n integer not null) external name 'udrcpp_example!gen_rows' engine udr;
create procedure ext_rows (start_n integer not null, end_n integer not null) returns (n integer not null)
  external name 'udrcpp_example!gen_rows' engine udr;
set term ^;
create procedure psql_exec (x int) as begin end^
create procedure psql_sel returns (y int) as begin y = 1; suspend; end^
set term ;^
commit;
"""

CHECK = """
set list on;
select trim(rdb$procedure_name) || ':' || coalesce(rdb$procedure_type, -1) || ':' || coalesce(rdb$procedure_outputs, -1) || ':' ||
  coalesce(trim(rdb$engine_name), '-') p from rdb$procedures where rdb$system_flag is distinct from 1 order by 1;
"""


def isql(args, script=""):
    return subprocess.run([ISQL, "-q", "-user", "SYSDBA"] + args, input=script, capture_output=True, text=True, env=ENV)


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        src, copy = Path(work) / "src.fdb", Path(work) / "copy.fdb"
        run = isql([], f"create database '{src}';\n{SETUP}")
        if run.stderr.strip():
            print("setup failed:", run.stderr)
            return 99
        script = isql(["-x", str(src)]).stdout
        body = "\n".join(l for l in script.splitlines() if "CREATE DATABASE" not in l)
        replay = isql([], f"create database '{copy}';\n{body}\ncommit;\n")
        want = re.findall(r"^P\s+(\S+)", isql([str(src)], CHECK).stdout, re.M)
        got = re.findall(r"^P\s+(\S+)", isql([str(copy)], CHECK).stdout, re.M)
        cases = [("7699-script-replays", not replay.stderr.strip(), " ".join(replay.stderr.split())[:110] or "no errors"),
                 ("procedures-match", got == want, f"{want} -> {got}")]
        header = [l for l in script.splitlines() if "EXT_NO_OUT" in l or "BEGIN" in l][:6]
        for name, ok, detail in cases:
            failed += not ok
            print(f"{'ok  ' if ok else 'FAIL'} {name}: {detail}")
        print("   header lines:", header)
    print(f"{len(cases) - failed}/{len(cases)} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
