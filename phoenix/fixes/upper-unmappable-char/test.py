"""Tests for UPPER of a character whose upper case its character set lacks (#5483).

    uv run --project phoenix/bench python phoenix/fixes/upper-unmappable-char/test.py <engine root>

Uses the tree's own isql, embedded, one database; values are built from hex so the client's encoding
doesn't matter. WIN1252 0x83 (f with hook) upper-cases to U+0191, which WIN1252 doesn't have; it must stay
as it is, as a character without an upper case does, instead of "Cannot transliterate". ISO8859_1 0xFF (upper
case U+0178) already stays, through its own case table, and is a control. Everything else is upper-cased
as before.
Exit code = failed cases.
"""
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
ENV = {k: v for k, v in os.environ.items() if k not in ("FIREBIRD_BOOT_BUILD", "LANG", "LC_ALL")} | {"FIREBIRD": str(ROOT), "LC_ALL": "C"}
ISQL = str(ROOT / "bin/isql")


def up(hexin, cs, n):
    return f"upper(cast(x'{hexin}' as varchar({n}) character set {cs}))"


def lit(hexout, cs, n):
    return f"cast(x'{hexout}' as varchar({n}) character set {cs})"


CASES = [
    ("5483-win1252-0x83", f"{up('83', 'win1252', 1)} = {lit('83', 'win1252', 1)}", "<true>"),
    ("win1252-mixed", f"{up('61836263', 'win1252', 4)} = {lit('41834243', 'win1252', 4)}", "<true>"),
    ("win1252-length-kept", f"octet_length({up('61836263', 'win1252', 4)})", "4"),
    ("iso8859_1-0xff", f"{up('ff', 'iso8859_1', 1)} = {lit('ff', 'iso8859_1', 1)}", "<true>"),
    ("iso8859_1-mixed", f"{up('61ff62', 'iso8859_1', 3)} = {lit('41ff42', 'iso8859_1', 3)}", "<true>"),
    ("win1252-in-where", f"(select count(*) from rdb$database where {up('83', 'win1252', 1)} starting {lit('83', 'win1252', 1)})", "1"),
    # unchanged
    ("win1252-e-acute", f"{up('e9', 'win1252', 1)} = {lit('c9', 'win1252', 1)}", "<true>"),
    ("win1252-y-diaeresis", f"{up('ff', 'win1252', 1)} = {lit('9f', 'win1252', 1)}", "<true>"),
    ("win1252-ascii", f"{up('616263', 'win1252', 3)} = {lit('414243', 'win1252', 3)}", "<true>"),
    ("iso8859_1-e-acute", f"{up('e9', 'iso8859_1', 1)} = {lit('c9', 'iso8859_1', 1)}", "<true>"),
    ("utf8-f-hook", f"{up('c692', 'utf8', 1)} = {lit('c691', 'utf8', 1)}", "<true>"),
    ("lower-0x83", f"lower({lit('83', 'win1252', 1)}) = {lit('83', 'win1252', 1)}", "<true>"),
]


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        db = Path(work) / "t.fdb"
        subprocess.run([ISQL, "-q", "-user", "SYSDBA"], input=f"create database '{db}';\n", capture_output=True, text=True, env=ENV)
        for name, expr, want in CASES:
            run = subprocess.run([ISQL, "-q", "-user", "SYSDBA", str(db)], input=f"set list on;\nselect {expr} r from rdb$database;\n",
                                 capture_output=True, text=True, env=ENV)
            m = re.search(r"^R\s+(.*?)\s*$", run.stdout, re.M)
            got = m.group(1) if m else (" ".join(run.stderr.split())[:100] or "(no row)")
            ok = got == want
            failed += not ok
            print(f"{'ok  ' if ok else 'FAIL'} {name}: {got}" + ("" if ok else f" (want {want})"))
    print(f"{len(CASES) - failed}/{len(CASES)} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
