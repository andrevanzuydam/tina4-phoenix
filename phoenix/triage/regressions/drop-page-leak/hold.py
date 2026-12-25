# Hold a database open through a server without any transaction: hold.py <engine root> <dsn> <seconds>
import sys, time
from firebird.driver import connect, driver_config
driver_config.fb_client_library.value = sys.argv[1] + "/lib/libfbclient.dylib"
con = connect(sys.argv[2], user="SYSDBA", password="masterkey", no_db_triggers=True)
print("holding", flush=True)
time.sleep(float(sys.argv[3]))
con.close()
