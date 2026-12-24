"""Issue 1449, worst case on master: B drops a table while A is halfway through reading it.

Expected (no bug, as on 5.0): B's COMMIT fails with "object ... is in use" and A reads all 20000 rows.
Prediction for master: B's COMMIT goes through; A then either reads the rest from pages that are being
freed, gets an error, or the server crashes. After the run gfix -v -full checks the database.
QUERY=<select> for A (default without ORDER BY, so A reads table pages); NOREADER=1 for the control.
Run: FB_ROOT=<engine root> FB_PORT=<port> python3 1449-cursor.py   (server started with qa.sh start)
"""
import os, subprocess, sys
sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from fb import fresh_db, connect, HOST, USER, PASSWORD, WORK, FB_ROOT
from firebird.driver import tpb, Isolation, TraAccessMode

con = fresh_db("1449cursor")
con.execute_immediate("create table t (id int, pad varchar(200))"); con.commit()
cur = con.cursor()
cur.execute("execute block as declare i int = 0; begin while (i < 20000) do begin insert into t values (:i, lpad('', 200, 'x')); i = i + 1; end end")
con.commit()
path = WORK / "1449cursor.fdb"

a = connect(f"{HOST}:{path}", user=USER, password=PASSWORD)
b = connect(f"{HOST}:{path}", user=USER, password=PASSWORD)
ca = a.cursor(); ca.execute(os.environ.get("QUERY", "select id, pad from t"))
first = ca.fetchmany(100); print("A read", len(first), "rows, last id", first[-1][0])

if os.environ.get("NOREADER"): ca.close(); a.commit()
tb = b.transaction_manager(tpb(Isolation.SNAPSHOT, lock_timeout=0)); tb.begin()
try:
    tb.execute_immediate("drop table t"); tb.commit(); print("B: DROP TABLE committed")
except Exception as e:
    print("B:", str(e).replace("\n", " | ")); tb.rollback()

try:
    if os.environ.get("NOREADER"): raise SystemExit
    rest = ca.fetchall(); print("A read", len(rest), "more rows, total", len(first) + len(rest),
                               "last id", rest[-1][0] if rest else None)
    bad = sum(1 for r in rest if r[1] != "x" * 200); print("A rows with wrong data:", bad)
    a.commit(); print("A: COMMIT ok")
except SystemExit:
    print("A: no reader")
except Exception as e:
    print("A:", str(e).replace("\n", " | "))
for c in (a, b):
    try: c.close()
    except Exception as e: print("close:", e)
con.close()
r = subprocess.run([str(FB_ROOT / "bin/gfix"), "-v", "-full", "-user", USER, "-password", PASSWORD, f"{HOST}:{path}"],
                   capture_output=True, text=True, env={**os.environ, "FIREBIRD": str(FB_ROOT)})
print("gfix -v -full:", (r.stdout + r.stderr).strip() or "no errors")
