"""Tests for BIN_SHL and BIN_SHR with a shift of the value's width or more (#5509).

    uv run --project phoenix/bench python phoenix/fixes/bin-shift-width/test.py <engine root>

Uses the tree's own isql, embedded, one database. A shift by 64 or more on a BIGINT (128 or more on an
INT128) moves every bit out: BIN_SHL gives 0, BIN_SHR gives 0 or -1 by the sign. Smaller shifts, NULL and a
negative count behave as before. Exit code = failed cases.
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
create table t (v bigint, s bigint);
create table t128 (v int128, s int);
commit;
insert into t values (120, 64);
insert into t values (-120, 65);
insert into t values (1, 4294967296);
insert into t128 values (1, 128);
insert into t128 values (-1, 200);
commit;
"""

I128 = "cast(1 as int128)"
CASES = [
    # the issue's own lines
    ("shr-120-63", "bin_shr(120, 63)", "0"),
    ("shr-120-64", "bin_shr(120, 64)", "0"),
    ("shr-120-65", "bin_shr(120, 65)", "0"),
    ("shr-neg120-63", "bin_shr(-120, 63)", "-1"),
    ("shr-neg120-64", "bin_shr(-120, 64)", "-1"),
    ("shr-neg120-65", "bin_shr(-120, 65)", "-1"),
    # left shifts
    ("shl-1-63", "bin_shl(1, 63)", "-9223372036854775808"),
    ("shl-1-64", "bin_shl(1, 64)", "0"),
    ("shl-1-65", "bin_shl(1, 65)", "0"),
    ("shl-neg1-64", "bin_shl(-1, 64)", "0"),
    ("shl-smallint-64", "bin_shl(cast(1 as smallint), 64)", "0"),
    # counts beyond 32 bits must not be truncated to an int
    ("shl-1-2pow32", "bin_shl(1, 4294967296)", "0"),
    ("shr-neg1-2pow32", "bin_shr(-1, 4294967296)", "-1"),
    ("shr-120-2pow32plus1", "bin_shr(120, 4294967297)", "0"),
    # unchanged below the width
    ("shr-120-1", "bin_shr(120, 1)", "60"),
    ("shr-neg120-2", "bin_shr(-120, 2)", "-30"),
    ("shl-120-2", "bin_shl(120, 2)", "480"),
    ("shl-5-0", "bin_shl(5, 0)", "5"),
    ("shl-3-62", "bin_shl(3, 62)", "-4611686018427387904"),
    ("null-count", "bin_shl(1, cast(null as int))", "<null>"),
    # INT128
    ("i128-shl-127", f"bin_shl({I128}, 127)", "-170141183460469231731687303715884105728"),
    ("i128-shl-128", f"bin_shl({I128}, 128)", "0"),
    ("i128-shr-neg1-128", "bin_shr(cast(-1 as int128), 128)", "-1"),
    ("i128-shl-2pow32plus1", f"bin_shl({I128}, 4294967297)", "0"),
    ("i128-shr-2pow100-1", f"bin_shr(bin_shl({I128}, 100), 1)", "633825300114114700748351602688"),
    # values and counts from columns
    ("table-bigint", "(select list(bin_shr(v, s) || ':' || bin_shl(v, s), ',') from (select v, s from t order by v))", "-1:0,0:0,0:0"),
    ("table-int128", "(select list(bin_shr(v, s) || ':' || bin_shl(v, s), ',') from (select v, s from t128 order by v))", "-1:0,0:0"),
]

ERRORS = [
    ("negative-count", "select bin_shl(1, -1) from rdb$database", "must be zero or positive"),
]


def isql(script, db=None):
    args = [ISQL, "-q", "-user", "SYSDBA"] + ([str(db)] if db else [])
    return subprocess.run(args, input=script, capture_output=True, text=True, env=ENV)


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        db = Path(work) / "t.fdb"
        run = isql(f"create database '{db}';\n{SETUP}")
        if run.returncode or run.stderr.strip():
            print("setup failed:", run.stderr)
            return 99
        for name, expr, want in CASES:
            out = isql(f"set list on;\nselect coalesce(cast({expr} as varchar(60)), '<null>') r from rdb$database;\n", db)
            m = re.search(r"^R\s+(.*?)\s*$", out.stdout, re.M)
            got = m.group(1) if m else (" ".join(out.stderr.split())[:100] or "(no row)")
            ok = got == want
            failed += not ok
            print(f"{'ok  ' if ok else 'FAIL'} {name}: {got}" + ("" if ok else f" (want {want})"))
        for name, query, want in ERRORS:
            err = " ".join(isql(f"{query};\n", db).stderr.split())
            ok = want in err
            failed += not ok
            print(f"{'ok  ' if ok else 'FAIL'} {name}: {err[:100]}" + ("" if ok else f" (want '{want}')"))
    total = len(CASES) + len(ERRORS)
    print(f"{total - failed}/{total} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
