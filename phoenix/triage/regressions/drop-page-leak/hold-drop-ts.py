# Drop a tablespace in a transaction and keep it uncommitted for a while, then commit or roll back:
#   hold-drop-ts.py <engine root> <dsn> <seconds> [commit|rollback]
import sys, time
from firebird.driver import connect, driver_config
driver_config.fb_client_library.value = sys.argv[1] + "/lib/libfbclient.dylib"
con = connect(sys.argv[2], user="SYSDBA", password="masterkey")
con.begin()
con.cursor().execute("drop tablespace ts")
print("drop tablespace executed, not committed", flush=True)
time.sleep(float(sys.argv[3]))
end = sys.argv[4] if len(sys.argv) > 4 else "commit"
try:
    if end == "rollback":
        con.rollback(); print("drop rolled back", flush=True)
    else:
        con.commit(); print("drop committed", flush=True)
except Exception as e:
    print("commit failed:", e, flush=True)
con.close()
