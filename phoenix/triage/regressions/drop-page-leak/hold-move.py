# Through a server: move table T into tablespace TS and roll back, then move it again and hold
# that transaction uncommitted for <seconds>, then roll it back too.
#   hold-move.py <engine root> <dsn> <seconds>
import sys, time
from firebird.driver import connect, driver_config
driver_config.fb_client_library.value = sys.argv[1] + "/lib/libfbclient.dylib"
con = connect(sys.argv[2], user="SYSDBA", password="masterkey")
cur = con.cursor()
con.begin(); cur.execute("alter table t set tablespace ts"); con.rollback()
con.begin(); cur.execute("alter table t set tablespace ts")
print("second move executed, not committed", flush=True)
time.sleep(float(sys.argv[3]))
con.rollback(); con.close()
print("second move rolled back", flush=True)
