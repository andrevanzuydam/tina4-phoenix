"""Tests for changing a parent row whose unique key has a NULL in it (#5248).

    uv run --project phoenix/bench python phoenix/fixes/fk-null-parent-key/test.py <engine root>

Uses the tree's own isql, embedded, a fresh database per case. A foreign key row with a NULL in it isn't checked
against its parent (the child side already accepts one with no parent), so it references nothing, and the
parent row with a NULL in its key can be updated or deleted; cascades leave such children alone. Full keys
must keep working as before. Each case prints one line 'R <text>'. Exit code = failed cases.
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
create table x (a int primary key, b int, c varchar(10));
alter table x add constraint ux unique (a, b);
create table y (id int primary key, a int, b int);
alter table y add constraint fky foreign key (a, b) references x (a, b);
create table z (id int primary key, a int, b int);
alter table z add constraint fkz foreign key (a, b) references x (a, b) on update cascade on delete cascade;
create table n (id int primary key, a int, b int);
alter table n add constraint fkn foreign key (a, b) references x (a, b) on update set null on delete set default;
create table p (id int primary key, xa int references x (a));
insert into x values (1, null, 'n');
insert into x values (2, 7, 'f');
commit;
"""

def show(q):
    return f"select 'R ' || coalesce(({q}), '<null>') r from rdb$database;"

# name, statements, expected R
CASES = [
    # #5248 as reported: the child with a NULL doesn't stop the parent's update
    ("5248-as-reported", "insert into z values (1, 1, null);\nupdate x set b = 1 where a = 1;\n"
                         + show("select (select b from x where a = 1) || '/' || cast(list(id || ':' || a || ':' || coalesce(b, '-')) as varchar(100)) from z"), "R 1/1:1:-"),
    ("no-action-update", "insert into y values (1, 1, null);\nupdate x set b = 1 where a = 1;\n"
                         + show("select b from x where a = 1"), "R 1"),
    ("no-action-delete", "insert into y values (1, 1, null);\ndelete from x where a = 1;\n"
                         + show("select count(*) from x"), "R 1"),
    ("cascade-delete-leaves-null-child", "insert into z values (1, 1, null);\ndelete from x where a = 1;\n"
                         + show("select count(*) || '/' || (select count(*) from z) from x"), "R 1/1"),
    ("set-null-update", "insert into n values (1, 1, null);\nupdate x set b = 3 where a = 1;\n"
                        + show("select (select b from x where a = 1) || ':' || a from n"), "R 3:1"),
    ("update-other-column", "insert into y values (1, 1, null);\nupdate x set c = 'm' where a = 1;\n"
                            + show("select c from x where a = 1"), "R m"),
    ("child-null-other-segment", "insert into x values (3, 9, 'g');\ninsert into y values (1, null, 9);\n"
                                 "update x set b = 10 where a = 3;\n" + show("select b from x where a = 3"), "R 10"),
    # controls: full keys still protected and cascaded
    ("full-key-no-action-update", "insert into y values (1, 2, 7);\nupdate x set b = 8 where a = 2;\n"
                                  + show("select b from x where a = 2"), "R 7"),
    ("full-key-no-action-delete", "insert into y values (1, 2, 7);\ndelete from x where a = 2;\n"
                                  + show("select count(*) from x"), "R 2"),
    ("full-key-cascade-update", "insert into z values (1, 2, 7);\nupdate x set b = 8 where a = 2;\n"
                                + show("select b from z"), "R 8"),
    ("full-key-cascade-delete", "insert into z values (1, 2, 7);\ndelete from x where a = 2;\n"
                                + show("select count(*) from z"), "R 0"),
    ("full-key-set-null", "insert into n values (1, 2, 7);\nupdate x set b = 8 where a = 2;\n"
                          + show("select coalesce(a, '-') || coalesce(b, '-') from n"), "R --"),
    ("primary-key-reference", "insert into p values (1, 1);\ndelete from x where a = 1;\n"
                              + show("select count(*) from x"), "R 2"),
    ("child-insert-null-no-parent", "insert into y values (1, 5, null);\n" + show("select count(*) from y"), "R 1"),
    ("child-insert-full-no-parent", "insert into y values (1, 5, 5);\n" + show("select count(*) from y"), "R 0"),
    ("unique-dupes-with-null", "insert into x values (4, null, 'q');\ninsert into y values (1, 4, null);\n"
                               "delete from x where a = 1;\n" + show("select count(*) from x"), "R 2"),
]


def isql(script, db=None):
    args = [ISQL, "-q", "-user", "SYSDBA"] + ([str(db)] if db else [])
    return subprocess.run(args, input=script, capture_output=True, text=True, env=ENV)


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        for i, (name, sql, want) in enumerate(CASES):
            db = Path(work) / f"d{i}.fdb"
            run = isql(f"create database '{db}' default character set utf8;\n{SETUP}")
            if run.returncode or run.stderr.strip():
                print("setup failed:", run.stderr)
                return 99
            out = isql(f"set list on;\n{sql}", db)
            m = re.search(r"^R\s+(R .*?)\s*$", out.stdout, re.M)
            got = m.group(1) if m else "(no row)"
            ok = got == want
            failed += not ok
            err = " ".join(out.stderr.split())[:110]
            print(f"{'ok  ' if ok else 'FAIL'} {name}: {got}" + ("" if ok else f" (want {want})") + (f"  [{err}]" if err else ""))
    print(f"{len(CASES) - failed}/{len(CASES)} passed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
