"""Tests for changing a multi-byte text column to NONE or OCTETS with fewer bytes (#5036).

    uv run --project phoenix/bench python phoenix/fixes/charset-none-capacity/test.py <engine root>

Uses the tree's own isql, embedded, a fresh database per case. NONE and OCTETS keep the old bytes one
character per byte, so a change that leaves fewer bytes than before must be refused ("must be at least N
characters"), and the data must stay readable. Changes with room, or between other character sets, work as
before. The rule counts data bytes, so CHAR <-> VARCHAR mixes and local temporary tables (LTT, whose ALTER
builds its lengths from descriptors) must not count the VARCHAR length word. Exit code = failed cases.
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

DATA = """
insert into test(id, s01) values (1, 'qwertyui');
insert into test(id, s01) values (2, 'âêûėżöé');
insert into test(id, s01) values (3, 'öüčřžéèê');
commit;
"""
READ = "select count(*) || ':' || sum(octet_length(s01)) r from test;"


def column(decl):
    return f"create table test (id int, s01 {decl});\ncommit;\n{DATA}"


# (name, setup, change, want_refused, want_read)
CASES = [
    ("5036-domain-none-15", column("varchar(8) character set utf8") + "create domain dmxx varchar(15) character set none;\ncommit;",
     "alter table test alter column s01 type dmxx;", "at least 32 characters", "3:38"),
    ("direct-none-15", column("varchar(8) character set utf8"), "alter table test alter column s01 type varchar(15) character set none;", "at least 32 characters", "3:38"),
    ("direct-none-31", column("varchar(8) character set utf8"), "alter table test alter column s01 type varchar(31) character set none;", "at least 32 characters", "3:38"),
    ("direct-octets-15", column("varchar(8) character set utf8"), "alter table test alter column s01 type varchar(15) character set octets;", "at least 32 characters", "3:38"),
    ("char-none-31", column("char(8) character set utf8"), "alter table test alter column s01 type char(31) character set none;", "at least 32 characters", None),
    ("alter-domain", "create domain dutf varchar(8) character set utf8;\ncreate table test (id int, s01 dutf);\ncommit;\n" + DATA,
     "alter domain dutf type varchar(15) character set none;", "at least 32 characters", "3:38"),
    # allowed, as before
    ("none-32-allowed", column("varchar(8) character set utf8"), "alter table test alter column s01 type varchar(32) character set none;", None, "3:38"),
    ("octets-32-allowed", column("varchar(8) character set utf8"), "alter table test alter column s01 type varchar(32) character set octets;", None, "3:38"),
    ("utf8-wider-allowed", column("varchar(8) character set utf8"), "alter table test alter column s01 type varchar(10) character set utf8;", None, "3:38"),
    ("none-to-none-same", "create table test (id int, s01 varchar(10) character set none);\ncommit;\ninsert into test values (1, 'abc');\ncommit;",
     "alter table test alter column s01 type varchar(10) character set none;", None, "1:3"),
    ("win1252-to-none-same", "create table test (id int, s01 varchar(10) character set win1252);\ncommit;\ninsert into test values (1, 'abc');\ncommit;",
     "alter table test alter column s01 type varchar(10) character set none;", None, "1:3"),
    # refused, as before
    ("none-shorter-refused", "create table test (id int, s01 varchar(10) character set none);\ncommit;",
     "alter table test alter column s01 type varchar(9) character set none;", "at least 10 characters", None),
    ("utf8-shorter-refused", column("varchar(8) character set utf8"), "alter table test alter column s01 type varchar(7) character set utf8;", "at least 8 characters", "3:38"),
    # NONE <-> OCTETS, same length: one byte per character both ways, allowed
    ("none-to-octets-same", "create table test (id int, s01 varchar(10) character set none);\ncommit;\ninsert into test values (1, 'abc');\ncommit;",
     "alter table test alter column s01 type varchar(10) character set octets;", None, "1:3"),
    ("octets-to-none-same", "create table test (id int, s01 varchar(10) character set octets);\ncommit;\ninsert into test values (1, 'abc');\ncommit;",
     "alter table test alter column s01 type varchar(10) character set none;", None, "1:3"),
    # CHAR <-> VARCHAR mixes: the byte rule counts data bytes, not the VARCHAR length word
    ("char-to-varchar-none-31", column("char(8) character set utf8"), "alter table test alter column s01 type varchar(31) character set none;", "at least 32 characters", "3:39"),
    ("char-to-varchar-none-32", column("char(8) character set utf8"), "alter table test alter column s01 type varchar(32) character set none;", None, "3:96"),
    ("varchar-to-char-none-32", column("varchar(8) character set utf8"), "alter table test alter column s01 type char(32) character set none;", None, "3:96"),
    ("varchar-to-char-none-31", column("varchar(8) character set utf8"), "alter table test alter column s01 type char(31) character set none;", "at least 32 characters", "3:38"),
]

# Local temporary tables live in one attachment, so these run setup, change and read in one isql
# session (-m merges errors into the output, MARK lines split it). The LTT path builds its own
# lengths from descriptors, so the VARCHAR length word must not count as data.
LTT = "create local temporary table test (id int, s01 {}) on commit preserve rows;\ncommit;\n" + DATA
LTT_CASES = [
    ("ltt-char-to-varchar-none-31", LTT.format("char(8) character set utf8"),
     "alter table test alter column s01 type varchar(31) character set none;", "at least 32 characters", "3:39"),
    ("ltt-varchar-to-char-none-32", LTT.format("varchar(8) character set utf8"),
     "alter table test alter column s01 type char(32) character set none;", None, "3:96"),
    ("ltt-varchar-none-15", LTT.format("varchar(8) character set utf8"),
     "alter table test alter column s01 type varchar(15) character set none;", "at least 32 characters", "3:38"),
    ("ltt-varchar-none-32", LTT.format("varchar(8) character set utf8"),
     "alter table test alter column s01 type varchar(32) character set none;", None, "3:38"),
    ("ltt-char-to-varchar-none-32", LTT.format("char(8) character set utf8"),
     "alter table test alter column s01 type varchar(32) character set none;", None, "3:96"),
]


def isql(script, db=None, merge=False):
    args = [ISQL, "-q", "-user", "SYSDBA"] + (["-m"] if merge else []) + ([str(db)] if db else [])
    return subprocess.run(args, input=script, capture_output=True, text=True, env=ENV)


def check(err, refused):
    err = err[err.find("-New size"):] if "-New size" in err else err
    problems = []
    if refused and refused not in err:
        problems.append(f"want refusal '{refused}', got '{err[:90] or 'accepted'}'")
    if not refused and err:
        problems.append(f"want accepted, got '{err[:90]}'")
    return problems


def run_ltt(name, setup, change, refused, read):
    with tempfile.TemporaryDirectory() as work:
        db = Path(work) / "t.fdb"
        mark = "select '{}' as mark from rdb$database;\n"
        script = (f"create database '{db}' default character set utf8;\n{setup}\nset list on;\n" + mark.format("CHANGE")
                  + f"{change}\ncommit;\n" + mark.format("READ") + f"{READ}\n")
        out = isql(script, merge=True).stdout
        before, during, after = (re.split(r"^MARK +(?:CHANGE|READ)$", out, flags=re.M) + ["", ""])[:3]
        problems = []
        if "Statement failed" in before or not after:
            problems.append(f"setup {' '.join(before.split())[-100:]}")
        else:
            problems = check(" ".join(during.split()), refused)
            got = next((l.split()[-1] for l in after.splitlines() if l.startswith("R ")), " ".join(after.split())[:90])
            if read and got != read:
                problems.append(f"read {got}, want {read}")
        return problems


def main():
    failed = 0
    for name, setup, change, refused, read in CASES:
        with tempfile.TemporaryDirectory() as work:
            db = Path(work) / "t.fdb"
            run = isql(f"create database '{db}' default character set utf8;\n{setup}\n")
            if run.returncode or run.stderr.strip():
                print(f"FAIL {name}: setup {' '.join(run.stderr.split())[:100]}")
                failed += 1
                continue
            err = " ".join(isql(f"{change}\ncommit;\n", db).stderr.split())
            problems = check(err, refused)
            if read:
                out = isql(f"set list on;\n{READ}\n", db)
                got = next((l.split()[-1] for l in out.stdout.splitlines() if l.startswith("R ")), " ".join(out.stderr.split())[:90])
                if got != read:
                    problems.append(f"read {got}, want {read}")
            failed += bool(problems)
            print(f"{'ok  ' if not problems else 'FAIL'} {name}" + (": " + "; ".join(problems) if problems else ""))
    for name, setup, change, refused, read in LTT_CASES:
        problems = run_ltt(name, setup, change, refused, read)
        failed += bool(problems)
        print(f"{'ok  ' if not problems else 'FAIL'} {name}" + (": " + "; ".join(problems) if problems else ""))
    total = len(CASES) + len(LTT_CASES)
    print(f"{total - failed}/{total} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
