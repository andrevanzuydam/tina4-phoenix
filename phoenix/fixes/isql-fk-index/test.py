"""Tests for SHOW TABLE and isql -x keeping a foreign key's own index (#5099).

    uv run --project phoenix/bench python phoenix/fixes/isql-fk-index/test.py <engine root>

Uses the tree's own isql, embedded. One database holds the foreign keys below. For each one, checks:
- what SHOW TABLE prints for it
- the ALTER TABLE ... FOREIGN KEY line isql -x writes
- that the script, run into a new database, gives the same index name and direction as the original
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

SETUP = """create table p (id int primary key, u int unique);
create table c (
  id int primary key,
  a int, b int, d int, e int, f int, g int, h int,
  constraint fk_desc foreign key (a) references p (id) using descending index c_a_desc,
  constraint fk_asc foreign key (b) references p (id) using index c_b_asc,
  constraint fk_named foreign key (d) references p (id),
  foreign key (e) references p (id),
  constraint fk_rules foreign key (f) references p (u) on delete cascade on update set null using descending index c_f_desc,
  constraint fk_same foreign key (g) references p (id) using index fk_same,
  foreign key (h) references p (id) using index c_h_unnamed
);
commit;
"""

# constraint (or the column, when the name is generated), SHOW TABLE line, isql -x clause after REFERENCES ...
CASES = [
    # #5099 itself
    ("FK_DESC", "Foreign key (A)    References PUBLIC.P (ID) uses explicit descending index C_A_DESC",
     "USING DESCENDING INDEX C_A_DESC"),
    ("FK_ASC", "Foreign key (B)    References PUBLIC.P (ID) uses explicit ascending index C_B_ASC",
     "USING INDEX C_B_ASC"),
    ("FK_RULES", "Foreign key (F)    References PUBLIC.P (U) On Update Set Null On Delete Cascade uses explicit descending index C_F_DESC",
     "ON UPDATE SET NULL ON DELETE CASCADE USING DESCENDING INDEX C_F_DESC"),
    ("(H)", "Foreign key (H)    References PUBLIC.P (ID) uses explicit ascending index C_H_UNNAMED",
     "USING INDEX C_H_UNNAMED"),
    # controls - the index the engine names itself is left out, as before
    ("FK_NAMED", "Foreign key (D)    References PUBLIC.P (ID)", ""),
    ("(E)", "Foreign key (E)    References PUBLIC.P (ID)", ""),
    ("FK_SAME", "Foreign key (G)    References PUBLIC.P (ID)", ""),
]

INDEXES = """set heading off;
select trim(coalesce(rc.rdb$constraint_name, '')) || ' ' || trim(rc.rdb$index_name) || ' ' || coalesce(i.rdb$index_type, 0)
  || ' ' || (select cast(list(trim(rdb$field_name)) as varchar(200)) from rdb$index_segments s where s.rdb$index_name = i.rdb$index_name)
from rdb$relation_constraints rc join rdb$indices i on i.rdb$index_name = rc.rdb$index_name
where rc.rdb$relation_name = 'C' and rc.rdb$constraint_type = 'FOREIGN KEY' order by 1;
"""


def isql(script, *args):
    return subprocess.run([ISQL, "-q", "-user", "SYSDBA", *args], input=script, capture_output=True, text=True, env=ENV)


def indexes(db):
    # constraint names INTEG_n differ between databases: key by the column instead
    rows = [l.split() for l in isql(INDEXES, str(db)).stdout.splitlines() if l.strip()]
    return {r[-1]: (r[1] if not r[1].startswith("RDB$FOREIGN") else "RDB$FOREIGN*", r[2]) for r in rows}


def main():
    failed = 0
    with tempfile.TemporaryDirectory() as work:
        db, copy = Path(work) / "d.fdb", Path(work) / "copy.fdb"
        setup = isql(f"create database '{db}';\n{SETUP}")
        if setup.stderr.strip():
            print("SETUP", setup.stderr.strip()[:200])
            return 1
        show = isql("show table c;\n", str(db)).stdout
        show_lines = [l.strip() for l in show.splitlines()]
        script = isql("", "-x", str(db)).stdout
        fk_lines = [l for l in script.splitlines() if "FOREIGN KEY" in l]
        rebuilt = isql(f"create database '{copy}';\n" + script.split("COMMIT WORK;", 1)[1] + "\ncommit;\n")
        original, again = indexes(db), indexes(copy)
        for name, shown, clause in CASES:
            col = name.strip("()") if name.startswith("(") else None
            pick = (lambda l: f"FOREIGN KEY ({col})" in l) if col else (lambda l: f"CONSTRAINT {name} " in l)
            line = next((l for l in fk_lines if pick(l)), "")
            tail = re.sub(r"^.*REFERENCES PUBLIC\.P \(\w+\) ?", "", line).rstrip(";").strip()
            ok_show = shown in show_lines
            ok_x = tail == clause
            ok = ok_show and ok_x
            failed += not ok
            print(f"{'PASS' if ok else 'FAIL'}  {name:<9} show {'ok' if ok_show else 'MISSING'}, -x: {tail or '(nothing)'}"
                  + ("" if ok_x else f"   (expected {clause or '(nothing)'})"))
        ok = not rebuilt.stderr.strip() and original == again
        failed += not ok
        print(f"{'PASS' if ok else 'FAIL'}  rebuild   indexes from the -x script match the original"
              + ("" if ok else f"\n      original {original}\n      rebuilt  {again}\n      {rebuilt.stderr.strip()[:200]}"))
        if not all(s in show_lines for _, s, _ in CASES):
            print("SHOW TABLE said:\n" + "\n".join(l for l in show_lines if l.startswith(("Foreign", "CONSTRAINT"))))
    print(f"{len(CASES) + 1 - failed} passed, {failed} failed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
