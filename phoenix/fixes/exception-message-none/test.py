"""Tests for EXCEPTION with a replacing message in non-ASCII text (#5988).

    uv run --project phoenix/bench python phoenix/fixes/exception-message-none/test.py <engine root>

Uses the tree's own isql, embedded; each script is sent in its connection's encoding with LC_ALL=C. On a
NONE connection `exception ex_1 'Nägin vaeva'` failed with "Malformed string" while the stored message and a
USING parameter with the same letters worked. The replacing text is now passed on as the parameters are.
Exit code = failed cases.
"""
import os
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
ENV = {k: v for k, v in os.environ.items() if k not in ("FIREBIRD_BOOT_BUILD", "LANG", "LC_ALL")} | {"FIREBIRD": str(ROOT), "LC_ALL": "C"}
ISQL = str(ROOT / "bin/isql")

# (name, db charset, connection charset/encoding, block, text that must appear)
CASES = [
    ("5988-none-override", "none", ("none", "cp1257"), "exception ex_1 'Nägin vaeva küll'", "Nägin vaeva küll"),
    ("none-stored-message", "none", ("none", "cp1257"), "exception ex_1", "Üldse ei tööta!"),
    ("none-using-parameter", "none", ("none", "cp1257"), "exception ex_2 using ('Nägin')", "Nägin"),
    ("utf8-override", "utf8", ("utf8", "utf-8"), "exception ex_1 'Nägin vaeva ☃'", "Nägin vaeva ☃"),
    ("win1252-override", "utf8", ("win1252", "cp1252"), "exception ex_1 'café crème'", "café crème"),
    ("win1252-using", "utf8", ("win1252", "cp1252"), "exception ex_2 using ('café')", "café"),
    ("ascii-override", "none", ("none", "cp1257"), "exception ex_1 'plain text'", "plain text"),
    ("override-from-variable", "none", ("none", "cp1257"), "exception ex_1 (select 'Õis' from rdb$database)", "Õis"),
]


def main():
    failed = 0
    for name, dbcs, (conncs, enc), block, want in CASES:
        with tempfile.TemporaryDirectory() as work:
            db = Path(work) / "t.fdb"
            script = (f"create database '{db}' user sysdba default character set {dbcs};\n"
                      "create exception ex_1 'Üldse ei tööta!';\ncreate exception ex_2 '@1';\ncommit;\n"
                      f"set term !;\nexecute block as begin {block}; end!\n")
            if "(select" in block:
                script = script.replace(f"begin {block}; end", "declare m varchar(50); begin m = 'Õis'; exception ex_1 m; end")
            run = subprocess.run([ISQL, "-q", "-user", "SYSDBA", "-ch", conncs], input=script.encode(enc),
                                 capture_output=True, env=ENV)
            out = (run.stdout + run.stderr).decode(enc, errors="replace")
            ok = want in out and "Malformed" not in out
            failed += not ok
            print(f"{'ok  ' if ok else 'FAIL'} {name}" + ("" if ok else f": {' '.join(out.split())[:110]}"))
    print(f"{len(CASES) - failed}/{len(CASES)} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
