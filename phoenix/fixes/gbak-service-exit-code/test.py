"""Tests for gbak's exit code when it runs through the service manager (#5789).

    uv run --project phoenix/bench python phoenix/fixes/gbak-service-exit-code/test.py <engine root>

Uses the tree's isql and gbak, embedded service manager (`-se service_mgr`). A restore of a truncated
backup printed "ERROR: Backup incomplete" and exited with 0 through the service manager (1 without it):
the gbak worker in the service exited without putting the failure in the service status. Each run has a
timeout, so a hang fails the case, and an empty stdin, as in a script (a cut backup makes gbak ask for the
next volume on stdin). Exit code = failed cases.
"""
import os
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
ENV = {k: v for k, v in os.environ.items() if k != "FIREBIRD_BOOT_BUILD"} | {"FIREBIRD": str(ROOT)}
ISQL, GBAK = str(ROOT / "bin/isql"), str(ROOT / "bin/gbak")


def gbak(*args):
    try:
        return subprocess.run([GBAK, "-user", "SYSDBA", *args], stdin=subprocess.DEVNULL, capture_output=True, text=True, env=ENV, timeout=60).returncode
    except subprocess.TimeoutExpired:
        return "hang"


def main():
    results = []
    with tempfile.TemporaryDirectory() as work:
        w = Path(work)
        db, fbk, cut = w / "t.fdb", w / "t.fbk", w / "cut.fbk"
        subprocess.run([ISQL, "-q", "-user", "SYSDBA"], input=f"create database '{db}';\ncreate table t (i int);\ncommit;\n"
                       "insert into t values (1);\ncommit;\n", capture_output=True, text=True, env=ENV)
        gbak("-b", str(db), str(fbk))
        cut.write_bytes(fbk.read_bytes()[: len(fbk.read_bytes()) // 2])

        def fresh(name):
            p = w / name
            p.unlink(missing_ok=True)
            return str(p)

        results.append(("5789-truncated-via-service", gbak("-c", "-se", "service_mgr", str(cut), fresh("r1.fdb")), "nonzero"))
        results.append(("truncated-direct", gbak("-c", str(cut), fresh("r2.fdb")), "nonzero"))
        results.append(("good-restore-via-service", gbak("-c", "-se", "service_mgr", str(fbk), fresh("r3.fdb")), 0))
        results.append(("good-backup-via-service", gbak("-b", "-se", "service_mgr", str(db), fresh("b.fbk")), 0))
        results.append(("restore-onto-existing-via-service", gbak("-c", "-se", "service_mgr", str(fbk), str(w / "r3.fdb")), "nonzero"))
        results.append(("backup-missing-db-via-service", gbak("-b", "-se", "service_mgr", str(w / "none.fdb"), fresh("b2.fbk")), "nonzero"))

    failed = 0
    for name, got, want in results:
        ok = (got not in (0, "hang")) if want == "nonzero" else got == want
        failed += not ok
        print(f"{'ok  ' if ok else 'FAIL'} {name}: exit {got}" + ("" if ok else f" (want {want})"))
    print(f"{len(results) - failed}/{len(results)} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
