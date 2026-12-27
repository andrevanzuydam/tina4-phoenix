"""Review 2, point 2: DROP PACKAGE BODY on routines the shared cache has never loaded.
Expected (written before running): while A's drop is uncommitted, B gets the old bodies (18, 18);
after A commits, B's new transaction gets "unimplemented package" for both.
Usage: FB_ROOT=<engine> FB_PORT=<port> python r1_never_loaded.py   (server already running)"""
import os, subprocess, tempfile, sys
from pathlib import Path
from firebird.driver import connect, driver_config, tpb, Isolation
root = Path(os.environ["FB_ROOT"]); port = os.environ["FB_PORT"]
driver_config.fb_client_library.value = str(root / "lib/libfbclient.dylib")
db = Path(tempfile.mkdtemp()) / "r1.fdb"; dsn = f"localhost/{port}:{db}"
setup = f"""create database '{dsn}' user SYSDBA password 'masterkey';
set term ^;
create package pk_d as begin function f_n returns integer; procedure p_n returns (r integer); end^
create package body pk_d as begin function f_n returns integer as begin return 18; end procedure p_n returns (r integer) as begin r = 18; end end^
commit^
"""
subprocess.run([str(root / "bin/isql"), "-q"], input=setup, text=True, check=True,
               env={**os.environ, "FIREBIRD": str(root)})
def call(con, label):
    for sql in ("select pk_d.f_n() from rdb$database", "execute procedure pk_d.p_n"):
        try:
            cur = con.cursor(); cur.execute(sql); print(label, sql.split()[1], cur.fetchone()[0])
        except Exception as e:
            print(label, sql.split()[1], "ERROR", str(e).splitlines()[0])
a = connect(dsn, user="SYSDBA", password="masterkey")
b = connect(dsn, user="SYSDBA", password="masterkey")
b.default_tpb = tpb(Isolation.READ_COMMITTED_READ_CONSISTENCY)
a.execute_immediate("drop package body pk_d")
b.begin(); call(b, "B while A's drop is uncommitted:"); b.commit()
a.commit()
b.begin(); call(b, "B after A commits:"); b.commit()
a.close(); b.close()
