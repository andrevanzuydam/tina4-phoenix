"""Execute one prepared ALTER TABLE that fails, three times, and print each error.
Usage: reexec.py <dsn> [<engine root for embedded>]"""
import sys
from firebird.driver import connect, create_database, driver_config

dsn = sys.argv[1]
if len(sys.argv) > 2:
    driver_config.fb_client_library.value = sys.argv[2] + '/lib/libfbclient.dylib'
con = create_database(dsn, user='SYSDBA', password='masterkey')
con.execute_immediate("create table t (a int, b varchar(1))")
con.commit()
cur = con.cursor()
ps = cur.prepare("alter table t alter b set default 'x', alter b to a")
for run in range(3):
    try:
        cur.execute(ps)
        con.commit()
        print(run, 'accepted')
    except Exception as e:
        con.rollback()
        print(run, ' | '.join(str(e).split('\n')))
con.drop_database()
