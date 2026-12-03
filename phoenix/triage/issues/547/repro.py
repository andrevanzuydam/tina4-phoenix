"""#547 Bad error messages on SELECT ? FROM.

Prepares the statements from the 2003 report on 6.0 and prints what each one
returns. Dyemanov's 2011 verdict was that only (2) and (3) deserved fixing.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
from fb import fresh_db, versions  # noqa: E402

con = fresh_db("547")
con.cursor().execute("create table t (id integer)")
con.commit()
print(f"-- {versions(con)}")

cases = [
    ("1", "select ? from t"),
    ("1b", "select cast(? as integer) from t"),
    ("2", "select id + ? from t"),
    ("3", "select id * ? from t"),
    ("4", "select 'a' + 1 from t"),
]
for label, sql in cases:
    cur = con.cursor()
    try:
        cur.prepare(sql)
        print(f"({label}) {sql}\n     prepared OK")
    except Exception as e:  # report the server's message verbatim
        msg = " | ".join(line.strip() for line in str(e).splitlines() if line.strip())
        print(f"({label}) {sql}\n     ERROR: {msg}")
con.close()
