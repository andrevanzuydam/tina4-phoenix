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

QA = Path(__file__).resolve().parents[2] / "qa" / "qa.sh"
USER = dict(user="SYSDBA", password="masterkey")  # local test credentials
ROOT = PORT = DB = None

from firebird.driver import connect, create_database, driver_config  # noqa: E402


def configure(root, client_library=None, db=None):
    """Point the tests at an engine tree set up with qa.sh (or, with db, at any server)."""
    global ROOT, PORT, DB
    ROOT = Path(root).resolve() if root else None
    if ROOT:
        os.environ["FIREBIRD"] = str(ROOT)
        PORT = next(line.split("=")[1].strip() for line in (ROOT / "firebird.conf").read_text().splitlines()
                    if line.startswith("RemoteServicePort"))
    driver_config.fb_client_library.value = str(client_library or ROOT / "lib/libfbclient.dylib")
    DB = db or f"localhost/{PORT}:{ROOT / 'examples/empbuild/qa/deep-expression.fdb'}"

STACK = "stack overflow"  # isc_exception_stack_overflow, as #8255 raises on Windows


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
    # "safe": either the right value (a big enough stack, e.g. Linux's 8 MB) or the stack error - never a crash
    ("sum-20k", f"select {chain('+', 20_000)} from rdb$database", ("safe", 20_000)),
    ("sum-200k", f"select {chain('+', 200_000)} from rdb$database", ("safe", 200_000)),
    ("mul-20k", f"select {chain('*', 20_000)} from rdb$database", ("safe", 1)),
    ("concat-20k", f"select char_length({chain(' || ', 20_000, chr(39) + 'a' + chr(39))}) from rdb$database",
     ("safe", 20_000)),
    ("parens-20k", f"select {parens(20_000)} from rdb$database", ("value", 1)),  # the parser keeps no node per pair
    ("case-20k", f"select {cases_(20_000)} from rdb$database", ("safe", 1)),
    ("psql-20k", "create or alter procedure p_deep returns (r bigint) as begin r = "
     f"{chain('+', 20_000)}; suspend; end", ("safe", None)),
    # review r2: DDL that describes and generates the expression outside the guarded passes
    # "nocrash": any error will do - with a bigger stack (Linux) the BLR size limit stops these first
    ("computed-40k", f"recreate table t_deep (a int, c computed by ({chain('+', 40_000, 'a')}))", ("nocrash", None)),
    ("index-40k", f"create index t_ix_deep on t_ix computed by ({chain('+', 40_000, 'a')})", ("nocrash", None)),
    ("agg-sum-20k", f"select count(*) + {chain('+', 20_000)} from rdb$database", ("safe", 20_001)),
]

SETUP = ["recreate table t_ix (a int)"]


def judge(kind, want, got_kind, got):
    if kind == "nocrash":
        return True
    if kind == "safe":
        return (got_kind == "error" and STACK in str(got).lower()) or (got_kind == "value" and got == want)
    if kind == "value":
        return got_kind == "value" and got == want
    return got_kind == "error" and want.lower() in str(got).lower()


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
    configure(sys.argv[1])
    if not server_alive():
        restart()
        con = create_database(DB, overwrite=True, **USER)
        con.close()
    for sql in SETUP:
        run(sql)
    failed = 0
    for name, sql, (kind, want) in CASES:
        got_kind, got = run(sql)
        alive = server_alive()
        if not alive:
            status, shown = "FAIL", "CRASH - the server process died"
            restart()
        else:
            ok = judge(kind, want, got_kind, got)
            status, shown = ("PASS" if ok else "FAIL"), f"{got_kind}: {str(got)[:110]}"
        failed += status == "FAIL"
        print(f"{status}  {name:<11} {shown}", flush=True)
    print(f"{len(CASES) - failed} passed, {failed} failed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
