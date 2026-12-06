"""Tests `gbak -c -buffers 0`, which clears the page buffers value in the restored header (#7588).

    uv run --project phoenix/bench python phoenix/fixes/gbak-buffers-zero/test.py <engine root>

Uses the tree's own gbak, gfix and gstat, embedded. The source database has 2048 page buffers in its
header (gfix -buffers), so a plain restore keeps 2048. There was no way to restore with none: gbak took
only positive values, "expected page buffers, encountered "0"". Exit code = failed cases.
"""
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
ENV = {k: v for k, v in os.environ.items() if k != "FIREBIRD_BOOT_BUILD"} | {"FIREBIRD": str(ROOT)}
BIN = ROOT / "bin"


def run(*args, stdin=None):
    return subprocess.run([str(a) for a in args], input=stdin, capture_output=True, text=True, env=ENV)


def buffers(db):
    out = run(BIN / "gstat", "-h", db).stdout
    m = re.search(r"Page buffers\s+(\d+)", out)
    return m.group(1) if m else "?"


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        w = Path(work)
        src, fbk = w / "src.fdb", w / "src.fbk"
        run(BIN / "isql", "-q", "-user", "SYSDBA", stdin=f"create database '{src}';\ncreate table t (i int);\ncommit;\n")
        run(BIN / "gfix", "-buffers", "2048", src, "-user", "SYSDBA")
        run(BIN / "gbak", "-b", src, fbk, "-user", "SYSDBA")
        cases = []
        for name, extra, want in (("7588-buffers-0", ["-buffers", "0"], "0"),
                                  ("buffers-75", ["-buffers", "75"], "75"),
                                  ("no-switch-keeps-2048", [], "2048")):
            dst = w / f"{name}.fdb"
            r = run(BIN / "gbak", "-c", *extra, fbk, dst, "-user", "SYSDBA")
            got = buffers(dst) if dst.exists() else " ".join((r.stdout + r.stderr).split())[:80]
            cases.append((name, got == want, got))
        r = run(BIN / "gbak", "-c", "-buffers", "x1", fbk, w / "bad.fdb", "-user", "SYSDBA")
        cases.append(("not-a-number-refused", "expected page buffers" in r.stderr + r.stdout, " ".join((r.stdout + r.stderr).split())[:70]))
        r = run(BIN / "gbak", "-b", "-buffers", "0", src, w / "b2.fbk", "-user", "SYSDBA")
        cases.append(("backup-with-buffers-refused", "only on restore" in r.stderr + r.stdout, " ".join((r.stdout + r.stderr).split())[:70]))
        for name, ok, detail in cases:
            failed += not ok
            print(f"{'ok  ' if ok else 'FAIL'} {name}: {detail}")
    print(f"{len(cases) - failed}/{len(cases)} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
