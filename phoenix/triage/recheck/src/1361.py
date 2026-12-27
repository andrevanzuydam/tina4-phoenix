import os, sys, tempfile
from pathlib import Path
ROOT = Path(sys.argv[1]).resolve(); os.environ["FIREBIRD"] = str(ROOT); os.environ.pop("FIREBIRD_BOOT_BUILD", None)
from firebird.driver import create_database, driver_config
driver_config.fb_client_library.value = str(ROOT / "lib/libfbclient.dylib")
with tempfile.TemporaryDirectory() as w:
    con = create_database(str(Path(w) / "l.fdb"), user="SYSDBA")
    con.execute_immediate("create table testtable (field1 varchar(10))"); con.commit()
    con.execute_immediate("insert into testtable values ('abc')"); con.commit()
    for sql, p in [("select count(*) from testtable where field1 like ?", "%abc%xxxxxxxxxxx"),
                   ("select count(*) from testtable where field1 like ?", "%abc%"),
                   ("select count(*) from testtable where field1 similar to ?", "%(abc|defghijklmnop)%"),
                   ("select count(*) from testtable where field1 starting with ?", "abcdefghijklmnop"),
                   ("select count(*) from testtable where field1 containing ?", "abcdefghijklmnop"),
                   ("select count(*) from testtable where field1 = ?", "abcdefghijklmnop")]:
        cur = con.cursor()
        try:
            cur.execute(sql, (p,)); print(sql.split("where ")[1], repr(p), "->", cur.fetchone()[0])
        except Exception as e:
            print(sql.split("where ")[1], repr(p), "-> error:", str(e).splitlines()[0][:60], str(e).splitlines()[-1][:60])
    con.drop_database()
