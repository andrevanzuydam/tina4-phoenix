# Hold a database open through a server with a transaction started now: hold-tra.py <engine root> <dsn> <seconds>
import sys, time
from firebird.driver import connect, driver_config
driver_config.fb_client_library.value = sys.argv[1] + "/lib/libfbclient.dylib"
con = connect(sys.argv[2], user="SYSDBA", password="masterkey")
con.begin()
con.cursor().execute("select count(*) from rdb$database").fetchall()
print("holding a transaction", flush=True)
time.sleep(float(sys.argv[3]))
con.rollback(); con.close()
