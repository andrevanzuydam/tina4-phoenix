"""Tests reading a blob after a seek over the network (#9101).

    uv run --project phoenix/bench python phoenix/fixes/remote-blob-seek-segment/test.py <engine root>

Builds seekread.cpp against the engine's headers and client library, starts and stops the tree's server itself
(phoenix/qa/qa.sh, port from firebird.conf) - give it an engine no QA run is using. SYSDBA / masterkey are the
local QA credentials. A small blob fetched over the network arrives inline and is read from the client's cache.
After a seek, the cache handed out bytes past the end of the data when the blob was written in more pieces than
the server packed it in. Each check seeks, reads to the end and compares with the blob's real tail; the same run
embedded is the reference. Exit code = failed checks.
"""
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
HERE = Path(__file__).resolve().parent
QA = HERE.parents[1] / "qa" / "qa.sh"
ENV = {k: v for k, v in os.environ.items() if k != "FIREBIRD_BOOT_BUILD"} | {"FIREBIRD": str(ROOT)}
PORT = re.search(r"^RemoteServicePort\s*=\s*(\d+)", (ROOT / "firebird.conf").read_text(), re.M).group(1)
CASES = ("issue", "sweep-stream", "sweep-many", "sweep-segmented")


def main():
    results = []
    with tempfile.TemporaryDirectory() as work:
        w = Path(work)
        os.chmod(work, 0o777)
        exe = w / "seekread"
        subprocess.run(["c++", "-std=c++17", f"-I{ROOT}/include", str(HERE / "seekread.cpp"), f"-L{ROOT}/lib",
                        "-lfbclient", f"-Wl,-rpath,{ROOT}", "-o", str(exe)], check=True)
        subprocess.run([str(QA), "start", str(ROOT)], capture_output=True)
        try:
            for where in ("remote", "embedded"):
                db = w / f"{where}.fdb"
                subprocess.run([str(ROOT / "bin/isql"), "-q", "-user", "SYSDBA"], env=ENV, capture_output=True,
                               input=f"create database '{db}' user sysdba;\n", text=True)
                if where == "remote":
                    os.chmod(db, 0o666)
                dsn = f"inet://localhost:{PORT}/{db}" if where == "remote" else str(db)
                for case in CASES:
                    out = subprocess.run([str(exe), dsn, case], env=ENV, capture_output=True, text=True, timeout=120)
                    lines = (out.stdout + out.stderr).splitlines()
                    bad = [l for l in lines if not l.startswith("ok ")]
                    results.append((f"{where}-{case}", not bad and bool(lines),
                                    f"{len(lines) - len(bad)}/{len(lines)} checks" + (f"; first: {bad[0]}" if bad else "")))
        finally:
            subprocess.run([str(QA), "stop", str(ROOT)], capture_output=True)
    failed = 0
    for name, ok, detail in results:
        failed += not ok
        print(f"{'ok  ' if ok else 'FAIL'} {name}: {detail}")
    print(f"{len(results) - failed}/{len(results)} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
