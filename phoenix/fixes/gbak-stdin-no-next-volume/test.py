"""Tests gbak -c stdin when the pipe ends before the backup does (#9187).

    uv run --project phoenix/bench python phoenix/fixes/gbak-stdin-no-next-volume/test.py <engine root>

Embedded only, no server. A restore from stdin that ran out of data asked for the next volume - "Done with
volume #0, "stdin" ... Name:" - and read the answer from the same stdin, so it read the pipe's leftovers as a
file name or, with a terminal, waited for one forever. It now stops with "unexpected end of file on backup
file". Each command gets 10 seconds; one still running then is killed and fails. Exit code = failed cases.
"""
import os
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
ENV = {k: v for k, v in os.environ.items() if k != "FIREBIRD_BOOT_BUILD"} | {"FIREBIRD": str(ROOT)}
GBAK = str(ROOT / "bin/gbak")


def run(args, data):
    try:
        r = subprocess.run([GBAK] + args, input=data, capture_output=True, env=ENV, timeout=10)
        return r.returncode, " ".join((r.stdout + r.stderr).decode("latin-1").split())
    except subprocess.TimeoutExpired:
        return None, "STILL RUNNING after 10 s (killed)"


def main():
    cases = []
    with tempfile.TemporaryDirectory() as work:
        w = Path(work)
        db = w / "t.fdb"
        subprocess.run([str(ROOT / "bin/isql"), "-q", "-user", "SYSDBA"], env=ENV, capture_output=True, text=True,
                       input=f"create database '{db}' user sysdba;\ncreate table t(s varchar(2000));\ncommit;\n"
                             "insert into t select lpad('x', 2000, 'y') from rdb$types;\ncommit;\n")
        fbk = subprocess.run([GBAK, "-b", str(db), "stdout", "-user", "SYSDBA"], env=ENV, capture_output=True).stdout
        last = len(fbk.rstrip(b"\0"))  # the backup ends in zero padding: cut inside the data
        for cut in (len(fbk) // 2, last - 1):
            code, out = run(["-c", "stdin", str(w / f"cut{cut}.fdb"), "-user", "SYSDBA"], fbk[:cut])
            ok = code not in (None, 0) and "unexpected end of file on backup file" in out and "Name:" not in out
            cases.append((f"9187-cut-at-{cut}-of-{len(fbk)}", ok, out[-110:]))
        code, out = run(["-c", "stdin", str(w / "full.fdb"), "-user", "SYSDBA"], fbk)
        cases.append(("whole-backup-via-stdin", code == 0 and (w / "full.fdb").exists(), out[:80] or "exit 0"))
        (w / "t.fbk").write_bytes(fbk)
        code, out = run(["-c", str(w / "t.fbk"), str(w / "file.fdb"), "-user", "SYSDBA"], b"")
        cases.append(("restore-from-file", code == 0 and (w / "file.fdb").exists(), out[:80] or "exit 0"))
    failed = 0
    for name, ok, detail in cases:
        failed += not ok
        print(f"{'ok  ' if ok else 'FAIL'} {name}: {detail}")
    print(f"{len(cases) - failed}/{len(cases)} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
