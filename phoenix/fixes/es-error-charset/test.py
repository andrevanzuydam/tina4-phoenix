"""Tests RDB$ERROR(MESSAGE) after an error inside EXECUTE STATEMENT, with a non-UTF8 connection (#7307).

    uv run --project phoenix/bench python phoenix/fixes/es-error-charset/test.py <engine root>

Uses the tree's own isql, embedded, a WIN1251 database. An exception with a Cyrillic message, raised by a
procedure called through EXECUTE STATEMENT, came back with its strings in the connection charset (WIN1251)
while the engine treats them as UTF8, so RDB$ERROR(MESSAGE) failed: "Cannot transliterate character
between character sets". A direct call, or a UTF8 connection, worked. Exit code = failed cases.
"""
import os
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
ENV = {k: v for k, v in os.environ.items() if k not in ("FIREBIRD_BOOT_BUILD", "LANG", "LC_ALL")} | {"FIREBIRD": str(ROOT), "LC_ALL": "C"}
ISQL = str(ROOT / "bin/isql")
CODECS = {"win1251": "cp1251", "utf8": "utf-8"}

SETUP = """
create exception exc_check 'Check data';
set term ^;
create procedure p_ru as begin exception exc_check 'Исключение'; end^
create procedure p_div as declare x int; begin x = 1 / 0; end^
set term ;^
commit;
"""


def block(call):
    return (f"set list on;\nset term ^;\nexecute block returns (m varchar(1024)) as begin {call}; "
            "when any do begin m = rdb$error(message); suspend; end end^\nset term ;^\n")


CASES = [
    ("7307-es-cyrillic", "execute statement 'execute procedure p_ru'", "Исключение"),
    ("direct-cyrillic", "execute procedure p_ru", "Исключение"),
    ("es-ascii-error", "execute statement 'execute procedure p_div'", "divide by zero"),
]


def isql(cs, script, db=None):
    args = [ISQL, "-q", "-user", "SYSDBA", "-ch", cs] + ([str(db)] if db else [])
    run = subprocess.run(args, input=script.encode(CODECS[cs]), capture_output=True, env=ENV)
    return run.stdout.decode(CODECS[cs], "replace"), run.stderr.decode(CODECS[cs], "replace")


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        for cs in ("win1251", "utf8"):
            db = Path(work) / f"{cs}.fdb"
            _, err = isql(cs, f"create database '{db}' default character set win1251;\n{SETUP}")
            if err.strip():
                print("setup failed:", err)
                return 99
            for name, call, want in CASES:
                out, err = isql(cs, block(call), db)
                ok = want in out and not err.strip()
                failed += not ok
                got = " ".join((out + err).split())[:110]
                print(f"{'ok  ' if ok else 'FAIL'} {name} ({cs}): {got}")
    total = 2 * len(CASES)
    print(f"{total - failed}/{total} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
