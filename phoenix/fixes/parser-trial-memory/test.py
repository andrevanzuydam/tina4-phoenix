"""Tests for the parser's memory on nested trial parses (nested parentheses).

    uv run --project phoenix/bench python phoenix/fixes/parser-trial-memory/test.py <engine root>

The engine must be set up with phoenix/qa/qa.sh setup. Each depth runs on a freshly started
server, and the server's peak memory footprint is read with macOS's `footprint` - RSS
misses it, because macOS compresses the zeroed stack copies. Exit code = failed cases.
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
DB = f"localhost/{PORT}:{ROOT / 'examples/empbuild/qa/parser-memory.fdb'}"
USER = dict(user="SYSDBA", password="masterkey")  # local test credentials

# depth -> peak footprint limit in MB. master: 2,000 -> 388 MB, 4,000 -> 1.4 GB, 8,000 -> 5.4 GB
MEMORY = {2_000: 150, 4_000: 200, 8_000: 300}

# statements whose parsing goes through trial parses; each must still give the same answer
PARSE = [
    ("parens-8k", "select " + "(" * 8_000 + "1" + ")" * 8_000 + " from rdb$database", 1),
    ("scalar-subquery", "select (select 1 from rdb$database) from rdb$database", 1),
    ("parenthesised-subquery", "select ((select 2 from rdb$database)) from rdb$database", 2),
    ("derived-table", "select a from (select 3 a from rdb$database) t", 3),
    ("parenthesised-query", "(select 4 from rdb$database)", 4),
    ("union-in-parens", "select x from ((select 5 x from rdb$database) union all (select 6 from rdb$database)) t order by x", 5),
    ("in-list-subquery", "select 7 from rdb$database where 1 in ((select 1 from rdb$database))", 7),
    ("nested-subqueries", "select (select (select (select 8 from rdb$database) from rdb$database) from rdb$database) from rdb$database", 8),
    ("arith-in-parens", "select ((1 + 2) * (3 + (4 - 1))) from rdb$database", 18),
    ("exists", "select 9 from rdb$database where exists ((select 1 from rdb$database))", 9),
    ("syntax-error-still", "select ((1 from rdb$database", "error: Token unknown"),
]


def qa(*args):
    subprocess.run([str(QA), *args, str(ROOT)], capture_output=True)


def fresh_server():
    qa("stop")
    subprocess.run(["pkill", "-9", "-f", f"{ROOT}/bin/firebird"], capture_output=True)
    time.sleep(1)
    qa("start")
    return int((ROOT / "firebird.pid").read_text())


def peak_mb(pid):
    out = subprocess.run(["footprint", str(pid)], capture_output=True, text=True).stdout
    line = next(line for line in out.splitlines() if "phys_footprint_peak:" in line)
    value, unit = line.split(":")[1].split()[:2]
    return float(value) * {"KB": 1 / 1024, "MB": 1, "GB": 1024}[unit]


def one(sql):
    try:
        with connect(DB, **USER) as con:
            return con.cursor().execute(sql).fetchone()[0]
    except Exception as e:
        return "error: " + " | ".join(line.strip() for line in str(e).splitlines() if line.strip())


def main():
    failed = 0
    pid = fresh_server()
    create_database(DB, overwrite=True, **USER).close()
    for depth, limit in MEMORY.items():
        pid = fresh_server()
        got = one("select " + "(" * depth + "1" + ")" * depth + " from rdb$database")
        mb = peak_mb(pid)
        ok = got == 1 and mb <= limit
        failed += not ok
        print(f"{'PASS' if ok else 'FAIL'}  memory-{depth:<6} peak {mb:8.0f} MB (limit {limit}), result {got}")
    pid = fresh_server()
    for name, sql, want in PARSE:
        got = one(sql)
        ok = (str(got).startswith("error:") and want[len("error: "):] in str(got)) if isinstance(want, str) else got == want
        failed += not ok
        print(f"{'PASS' if ok else 'FAIL'}  {name:<22} {str(got)[:80]}")
    qa("stop")
    print(f"{len(MEMORY) + len(PARSE) - failed} passed, {failed} failed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
