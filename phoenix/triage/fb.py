"""Shared helpers for Python reproduction scripts against the Firebird 6 snapshot."""
import os
from pathlib import Path

from firebird.driver import connect, connect_server, create_database, driver_config

FB_ROOT = Path(os.environ.get("FB_ROOT", Path.home() / ".local/firebird6/server"))
os.environ.setdefault("FIREBIRD", str(FB_ROOT))
driver_config.fb_client_library.value = str(FB_ROOT / "lib/libfbclient.dylib")

PORT = os.environ.get("FB_PORT", "3056")
HOST = f"localhost/{PORT}"
USER, PASSWORD = "SYSDBA", "masterkey"  # local benchmark credentials
WORK = Path(__file__).resolve().parent / "work"

# connect_server() takes a *configured server name*, not an address. An unknown
# name falls back to server_defaults, whose host is empty, and the driver then
# attaches to the bare "service_mgr" - the embedded engine inside this process.
# Register the snapshot server by name so services go over TCP.
_srv_cfg = driver_config.register_server("fb6")
_srv_cfg.host.value = "localhost"
_srv_cfg.port.value = PORT


def fresh_db(name: str, charset: str = "UTF8"):
    """Create an empty database in triage/work and return a connection to it."""
    WORK.mkdir(exist_ok=True)
    path = WORK / f"{name}.fdb"
    path.unlink(missing_ok=True)
    return create_database(f"{HOST}:{path}", user=USER, password=PASSWORD, charset=charset)


def server():
    srv = connect_server("fb6", user=USER, password=PASSWORD)
    print(f"-- services attached to: {srv.host}")
    return srv


def versions(con) -> str:
    cur = con.cursor()
    cur.execute("select rdb$get_context('SYSTEM','ENGINE_VERSION') from rdb$database")
    server_version = con.info.firebird_version.splitlines()[0]
    return f"engine {cur.fetchone()[0]}, {server_version}"
