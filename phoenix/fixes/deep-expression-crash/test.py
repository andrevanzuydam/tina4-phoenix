"""Tests for the deep-expression crash (#739).

Each case runs one statement against a running server, then checks the server still
answers. A crashed server is recorded as CRASH and restarted before the next case.

    uv run --project phoenix/bench python phoenix/fixes/deep-expression-crash/test.py <engine root>

The engine must have been set up with phoenix/qa/qa.sh setup (it reads the port from
firebird.conf). The exit code is the number of failed cases.
"""
import os
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
QA = Path(__file__).resolve().parents[2] / "qa" / "qa.sh"
PORT = next(line.split("=")[1].strip() for line in (ROOT / "firebird.conf").read_text().splitlines()
            if line.startswith("RemoteServicePort"))
os.environ["FIREBIRD"] = str(ROOT)

from firebird.driver import connect, create_database, driver_config  # noqa: E402

driver_config.fb_client_library.value = str(ROOT / "lib/libfbclient.dylib")
DB = f"localhost/{PORT}:{ROOT / 'examples/empbuild/qa/deep-expression.fdb'}"
USER = dict(user="SYSDBA", password="masterkey")  # local test credentials

STACK = "stack size insufficient"


def chain(op, n, term="1"):
    return op.join([term] * n)


def parens(n):
    return "(" * n + "1" + ")" * n


def cases_(n):
    return "case when 1 = 1 then " * n + "1" + " else 0 end" * n


CASES = [
    # name, statement, expect: ("value", v) or ("error", text)
    ("sum-1k", f"select {chain('+', 1_000)} from rdb$database", ("value", 1_000)),
    ("concat-1k", f"select char_length({chain(' || ', 1_000, chr(39) + 'a' + chr(39))}) from rdb$database",
     ("value", 1_000)),
    ("sum-20k", f"select {chain('+', 20_000)} from rdb$database", ("error", STACK)),
    ("sum-200k", f"select {chain('+', 200_000)} from rdb$database", ("error", STACK)),
    ("mul-20k", f"select {chain('*', 20_000)} from rdb$database", ("error", STACK)),
    ("concat-20k", f"select {chain(' || ', 20_000, chr(39) + 'a' + chr(39))} from rdb$database", ("error", STACK)),
    ("parens-20k", f"select {parens(20_000)} from rdb$database", ("value", 1)),  # the parser keeps no node per pair
    ("case-20k", f"select {cases_(20_000)} from rdb$database", ("error", "")),
    ("psql-20k", "create procedure p_deep returns (r bigint) as begin r = "
     f"{chain('+', 20_000)}; suspend; end", ("error", STACK)),
]


def server_alive():
    try:
        with connect(DB, **USER) as con:
            return con.cursor().execute("select 1 from rdb$database").fetchone()[0] == 1
    except Exception:
        return False


def restart():
    subprocess.run([str(QA), "stop", str(ROOT)], capture_output=True)
    subprocess.run(["pkill", "-9", "-f", f"{ROOT}/bin/firebird"], capture_output=True)
    time.sleep(1)
    subprocess.run([str(QA), "start", str(ROOT)], capture_output=True, check=True)


def run(sql):
    try:
        with connect(DB, **USER) as con:
            cur = con.cursor()
            cur.execute(sql)
            row = cur.fetchone() if cur.description else None
            con.commit()
            return "value", row[0] if row else None
    except Exception as e:
        return "error", " | ".join(line.strip() for line in str(e).splitlines() if line.strip())


def main():
    if not server_alive():
        restart()
        con = create_database(DB, overwrite=True, **USER)
        con.close()
    failed = 0
    for name, sql, (kind, want) in CASES:
        got_kind, got = run(sql)
        alive = server_alive()
        if not alive:
            status, shown = "FAIL", "CRASH - the server process died"
            restart()
        else:
            ok = got_kind == kind and (got == want if kind == "value" else want.lower() in str(got).lower())
            status, shown = ("PASS" if ok else "FAIL"), f"{got_kind}: {str(got)[:110]}"
        failed += status == "FAIL"
        print(f"{status}  {name:<11} {shown}", flush=True)
    print(f"{len(CASES) - failed} passed, {failed} failed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
