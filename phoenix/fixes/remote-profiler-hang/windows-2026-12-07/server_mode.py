import os, sys
from firebird.driver import connect, driver_config
driver_config.fb_client_library.value = os.environ["FB_CLIENT"]
q = "select mon$server_pid from mon$attachments where mon$attachment_id = current_connection"
with connect(sys.argv[1], user="SYSDBA", password="masterkey") as a, connect(sys.argv[1], user="SYSDBA", password="masterkey") as b:
    pa = a.cursor().execute(q).fetchone()[0]; pb = b.cursor().execute(q).fetchone()[0]
    print(f"MODE: server pids {pa} and {pb} -> {'Classic (one process per attachment)' if pa != pb else 'SuperServer (shared process)'}")
