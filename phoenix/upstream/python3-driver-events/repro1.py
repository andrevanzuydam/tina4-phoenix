"""Register one database event through firebird-driver - crashes on macOS arm64?"""
import os, platform, sys, threading, time
from importlib.metadata import version
from firebird.driver import connect, create_database, driver_config
__version__ = version("firebird-driver")
root = os.environ.get("FB_ROOT", os.path.expanduser("~/.local/firebird6/server"))
driver_config.fb_client_library.value = root + "/lib/libfbclient.dylib"
db = "localhost/3056:" + os.path.join(os.path.dirname(os.path.abspath(__file__)), "ev.fdb")
print(f"firebird-driver {__version__}, Python {platform.python_version()}, {platform.machine()}", flush=True)
con = create_database(db, user="SYSDBA", password="masterkey", overwrite=True)
con.execute_immediate("create procedure fire as begin post_event 'phoenix'; end")
con.commit()
with con.event_collector(["phoenix"]) as events:
    print("registered", flush=True); time.sleep(1)
    con2 = connect(db, user="SYSDBA", password="masterkey")
    con2.cursor().callproc("fire"); con2.commit()
    print("counts:", events.wait(timeout=5), flush=True)
    con2.close()
con.drop_database()
print("ok", flush=True)
