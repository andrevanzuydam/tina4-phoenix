"""issue 9422: a rejected bring-online leaves the remote services attachment unusable.
Follows the issue's manual steps with firebird-driver (services are its row in testing-method.md).
Usage: FB_ROOT=<engine root> FB_PORT=<port> python repro.py <work dir>"""
import os, sys, subprocess
from pathlib import Path
from firebird.driver import (connect, connect_server, create_database, driver_config,
                             OnlineMode, ShutdownMethod, ShutdownMode, DatabaseError)

root = Path(os.environ["FB_ROOT"]); port = os.environ["FB_PORT"]
driver_config.fb_client_library.value = str(root / "lib/libfbclient.dylib")
cfg = driver_config.register_server("scr"); cfg.host.value = "localhost"; cfg.port.value = port
U, P = "SYSDBA", "masterkey"  # local test credentials
work = Path(sys.argv[1])
if not os.environ.get("REMOTE_PATHS"): work.mkdir(parents=True, exist_ok=True)
db = str(work / "svc_retry.fdb")
if not os.environ.get("REMOTE_PATHS"): Path(db).unlink(missing_ok=True)
dsn = f"localhost/{port}:{db}"
create_database(dsn, user=U, password=P).close()

def attach(): return connect_server("scr", user=U, password=P)
def online(s): s.database.bring_online(database=db, mode=OnlineMode.NORMAL)
def mode():
    with connect(dsn, user=U, password=P) as c:
        cur = c.cursor(); cur.execute("select mon$shutdown_mode from mon$database"); return cur.fetchone()[0]
def step(name, f):
    try:
        r = f(); print(f"{name}: OK{'' if r is None else ' ' + str(r)}")
    except DatabaseError as e:
        print(f"{name}: ERROR {e.sqlcode if hasattr(e,'sqlcode') else ''} gds={getattr(e,'gds_codes',None)} {str(e).splitlines()[0]}")

a = attach()
print("version:", a.info.version)
step("1 A shutdown single forced 0", lambda: a.database.shutdown(database=db, mode=ShutdownMode.SINGLE, method=ShutdownMethod.FORCED, timeout=0))
s1 = connect(dsn, user=U, password=P)
cur = s1.cursor(); cur.execute("select mon$shutdown_mode from mon$database"); print("2 S1 mode:", cur.fetchone()[0]); s1.commit()
step("3 A online while S1 connected (expected error)", lambda: online(a))
s1.close(); print("4 S1 closed")
step("5 A online again", lambda: online(a))
step("6 mode", mode)
step("5b A server_version on the same handle", lambda: a.info.version)
b = attach()
step("7 B online", lambda: online(b))
step("8 mode", mode)
b.close()
step("9 A close", a.close)
