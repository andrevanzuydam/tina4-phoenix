"""Tests for OVERLAY on a binary blob, first evaluation included (#5629).

    uv run --project phoenix/bench python phoenix/fixes/overlay-binary-blob/test.py <engine root>

Uses the tree's own isql, embedded, one database. The first OVERLAY call read a binary blob through the
binary-to-text filter (every byte became '.'); later calls were right, so the first row of a query was
corrupted. Each result is compared in full with the same value built from SUBSTRING and ||.
Exit code = failed cases.
"""
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
ENV = {k: v for k, v in os.environ.items() if k != "FIREBIRD_BOOT_BUILD"} | {"FIREBIRD": str(ROOT)}
ISQL = str(ROOT / "bin/isql")

SETUP = """
create table users (id int, prava blob, txt blob sub_type text character set utf8);
create view v1 as select id from users;
commit;
set term ^;
execute block as declare s varchar(500) character set octets = ''; declare i int = 0; begin
  while (i < 403) do begin s = s || ascii_char(mod(i, 2)); i = i + 1; end
  insert into users values (1, :s, 'čšž-one');
  insert into users values (2, substring(:s from 1 for 402), 'two');
  insert into users values (3, substring(:s from 2 for 399), 'tři');
end^
set term ;^
commit;
"""

OV = "overlay(prava placing ascii_char(1) from 200 for 1)"
EXP = "substring(prava from 1 for 199) || ascii_char(1) || substring(prava from 201)"


def same(where, a=OV, b=EXP):
    return (f"(select count(*) from users where {where} and crypt_hash(cast({a} as blob sub_type binary) using sha256) = "
            f"crypt_hash(cast({b} as blob sub_type binary) using sha256))")


CASES = [
    ("5629-first-row-403", same("id = 1"), "1"),
    ("all-rows", same("1 = 1"), "3"),
    ("first-byte-kept", "(select ascii_val(" + OV + ") from users where id = 1)", "0"),
    ("length-kept", "(select octet_length(" + OV + ") from users where id = 1)", "403"),
    ("placed-byte", "(select ascii_val(substring(" + OV + " from 200 for 1)) from users where id = 1)", "1"),
    ("single-row-query", "(select ascii_val(substring(" + OV + " from 1 for 1)) from users where id = 3)", "1"),
    ("insert-longer", same("id = 2", "overlay(prava placing x'0202' from 5 for 1)",
                           "substring(prava from 1 for 4) || x'0202' || substring(prava from 6)"), "1"),
    ("binary-placing-blob", same("id = 1", "overlay(prava placing cast(x'0303' as blob sub_type binary) from 1 for 2)",
                                 "x'0303' || substring(prava from 3)"), "1"),
    # text blobs, as before
    ("text-blob", "(select cast(overlay(txt placing 'X' from 2 for 1) as varchar(20)) from users where id = 1)", "čXž-one"),
    ("text-blob-later-row", "(select cast(overlay(txt placing 'X' from 2 for 1) as varchar(20)) from users where id = 3)", "tXi"),
    ("varchar", "overlay('abcdef' placing 'XY' from 3 for 2)", "abXYef"),
    # review r1: the first row read a text blob in another charset untransliterated (raw ISO8859_1
    # bytes inside a UTF8 result); later rows were transliterated
    ("charset-first-row", "cast(overlay(cast('abcdefgh' as blob sub_type text character set utf8) placing "
                          "cast(cast('áé' as varchar(2) character set iso8859_1) as blob sub_type text character set iso8859_1) "
                          "from 3 for 0) as varchar(20) character set utf8)", "abáécdefgh"),
    # review r2b: other subtypes on the first row behave as on later rows
    ("user-subtype-first-row", "(select count(*) from rdb$database where crypt_hash(cast(overlay(cast(x'010203' as blob sub_type -1) "
                               "placing x'FF' from 2 for 1) as blob sub_type binary) using sha256) = crypt_hash(x'01FF03' using sha256))", "1"),
    ("blr-subtype-raw-first-row", "(select octet_length(overlay(rdb$view_blr placing 'x' from 1 for 0)) - octet_length(rdb$view_blr) "
                                  "from rdb$relations where rdb$relation_name = 'V1')", "1"),
    ("blr-with-text-blob", "(select octet_length(overlay(rdb$view_blr placing cast('x' as blob sub_type text) from 1 for 0)) "
                           "from rdb$relations where rdb$relation_name = 'V1')", "ERROR:nofilter"),
]


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        db = Path(work) / "t.fdb"
        run = subprocess.run([ISQL, "-q", "-user", "SYSDBA", "-ch", "utf8"], input=f"create database '{db}' default character set utf8;\n{SETUP}",
                             capture_output=True, text=True, env=ENV)
        if run.stderr.strip():
            print("setup failed:", run.stderr)
            return 99
        for name, expr, want in CASES:
            run = subprocess.run([ISQL, "-q", "-user", "SYSDBA", "-ch", "utf8", str(db)],
                                 input=f"set list on;\nselect cast({expr} as varchar(40)) r from rdb$database;\n",
                                 capture_output=True, text=True, env=ENV)
            m = re.search(r"^R\s+(.*?)\s*$", run.stdout, re.M)
            got = m.group(1) if m else (" ".join(run.stderr.split())[:100] or "(no row)")
            if want.startswith("ERROR:") and not m and "filter" in run.stderr.lower():
                got = "ERROR:nofilter"
            ok = got == want
            failed += not ok
            print(f"{'ok  ' if ok else 'FAIL'} {name}: {got}" + ("" if ok else f" (want {want})"))
    print(f"{len(CASES) - failed}/{len(CASES)} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
