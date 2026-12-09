"""issue 9394: populate t(id, b1..bN) with blobs written through the API, as the reporter's repro.py does.
Usage: FB_ROOT=<client root> python populate.py <dsn> <ncols> <rows> <KiB>"""
import os, sys
from pathlib import Path
from firebird.driver import create_database, driver_config
driver_config.fb_client_library.value = str(Path(os.environ["FB_ROOT"]) / "lib/libfbclient.dylib")
dsn, n, rows, kib = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4])
con = create_database(dsn, user="SYSDBA", password="masterkey")  # local test credentials
cols = ", ".join(f"b{i} blob" for i in range(1, n + 1))
con.execute_immediate(f"create table t (id integer, {cols})"); con.commit()
cur = con.cursor()
ins = f"insert into t values (?, {', '.join('?' * n)})"
for r in range(rows):
    cur.execute(ins, [r] + [os.urandom(kib * 1024) for _ in range(n)])
con.commit()
cur.execute("select count(*), octet_length(max(b1)) from t"); print("populated", n, "cols:", cur.fetchone())
con.close()
