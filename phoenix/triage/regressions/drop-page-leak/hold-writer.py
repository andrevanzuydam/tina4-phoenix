# Through a server: insert one row into T and hold that transaction uncommitted for <seconds>.
#   hold-writer.py <engine root> <dsn> <seconds>
import sys, time
from firebird.driver import connect, driver_config
driver_config.fb_client_library.value = sys.argv[1] + "/lib/libfbclient.dylib"
con = connect(sys.argv[2], user="SYSDBA", password="masterkey")
con.begin()
con.cursor().execute("insert into t values (-1, 'w')")
print("writer holding an insert", flush=True)
time.sleep(float(sys.argv[3]))
con.rollback(); con.close()
