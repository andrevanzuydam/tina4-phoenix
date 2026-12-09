"""issues 9387 / 9388: leave one two-database transaction in limbo, written by fbclient's own prepare().
The databases are attached embedded (plain paths, as the reporter's default), so the description holds
the exact path. Each absolute path is padded to <path-length> bytes (0 = no padding).
Usage: FB_ROOT=<engine root> python limbo.py <dir> <path-length>"""
import os, sys
from pathlib import Path
from firebird.driver import create_database, driver_config, DistributedTransactionManager, DefaultAction
root = Path(os.environ["FB_ROOT"]); os.environ["FIREBIRD"] = str(root)
driver_config.fb_client_library.value = str(root / "lib/libfbclient.dylib")
d = Path(sys.argv[1]).resolve(); plen = int(sys.argv[2]); d.mkdir(parents=True, exist_ok=True)
paths = []
for label in "ab":
    base = str(d / f"{label}.fdb")
    pad = max(0, plen - len(base)) if plen else 0
    p = Path(str(d / (label + "x" * pad + ".fdb"))); p.unlink(missing_ok=True); paths.append(p)
cons = [create_database(str(p), user="SYSDBA") for p in paths]   # embedded: user name trusted
for c in cons:
    c.execute_immediate("create table repro (id integer primary key)"); c.commit()
m = DistributedTransactionManager(cons, default_action=DefaultAction.ROLLBACK)
m.begin()
for c in cons:
    cur = m.cursor(c); cur.execute("insert into repro values (1)"); cur.close()
m.prepare()
tra = m._tra; tra.disconnect(); tra._refcnt = 0; m._tra = None   # leave it in limbo
m.close()
for c in cons: c.close()
for p in paths: print(f"{len(str(p).encode())} {p}")
