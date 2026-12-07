"""Tests expression and partial indexes built by parallel workers (#9280).

    uv run --project phoenix/bench python phoenix/fixes/parallel-index-session-settings/test.py <engine root>

Builds parindex.cpp against the engine's headers and client library and runs it embedded - no server. The engine's
firebird.conf needs MaxParallelWorkers >= 4 (phoenix/qa/qa.sh setup writes 8). A session at time zone +12:00 and
DECFLOAT rounding DOWN builds two expression indexes and a partial one over 30,000 rows (3 pointer pages); every
row must come back through each index as through a natural scan. The extra workers used their own pooled
session's defaults instead, so with 4 workers only part of the rows were found. Exit code = failed checks.
"""
import os
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
HERE = Path(__file__).resolve().parent
ENV = {k: v for k, v in os.environ.items() if k != "FIREBIRD_BOOT_BUILD"} | {"FIREBIRD": str(ROOT)}


def main():
    lines = []
    with tempfile.TemporaryDirectory() as work:
        w = Path(work)
        exe = w / "parindex"
        subprocess.run(["c++", "-std=c++17", f"-I{ROOT}/include", str(HERE / "parindex.cpp"), f"-L{ROOT}/lib",
                        "-lfbclient", f"-Wl,-rpath,{ROOT}", "-o", str(exe)], check=True)
        for workers in (1, 4, 8):
            out = subprocess.run([str(exe), str(w / f"w{workers}.fdb"), str(workers)], env=ENV, capture_output=True,
                                 text=True, timeout=600)
            lines += [(workers, l) for l in (out.stdout + out.stderr).splitlines()]
    failed = 0
    for workers, l in lines:
        ok = l.startswith("ok ")
        failed += not ok
        print(f"{'ok  ' if ok else 'FAIL'} workers-{workers}-{l[3:] if ok else l[5:]}")
    print(f"{len(lines) - failed}/{len(lines)} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
