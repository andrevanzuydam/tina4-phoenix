"""Prepared DDL executed more than once: each execution must see the table as it is now.
Usage: test.py <engine root> [case numbers, comma-separated]   (embedded, through that engine's libfbclient)
Prints one line per case: PASS/FAIL, then what each execution gave."""
import os, sys, tempfile
from firebird.driver import connect, create_database, driver_config

root = sys.argv[1]
driver_config.fb_client_library.value = root + '/lib/libfbclient.dylib'
tmp = tempfile.mkdtemp(prefix='pra-')
server = os.environ.get('PRA_SERVER')   # e.g. localhost/3051: runs through a server, databases in /tmp there
if server:
    tmp = '/tmp'


def run(ps_text, setup, between=None, times=3, commit=True, after=None):
    """Prepare ps_text once, execute it `times` times; `between[i]` runs before execution i."""
    db = os.path.join(tmp, f'{abs(hash((ps_text, str(between))))}.fdb')
    if server:
        db = f'{server}:{db}'
    con = create_database(db, user='SYSDBA', password='masterkey')
    try:
        for s in setup:
            con.execute_immediate(s)
            con.commit()
        cur = con.cursor()
        ps = cur.prepare(ps_text)
        out = []
        for i in range(times):
            for s in (between or {}).get(i, []):
                con.execute_immediate(s)
                con.commit()
            try:
                cur.execute(ps)
                con.commit() if commit else None
                out.append('ok')
            except Exception as e:
                con.rollback()
                out.append(str(e).split('\n')[-1].strip())
        if after:
            cur.execute(after)
            out.append(','.join(r[0].strip() for r in cur.fetchall()))
        return out
    finally:
        con.drop_database()


cases = []


only = set(sys.argv[2].split(',')) if len(sys.argv) > 2 else None
n = 0


def case(name, got, want):
    ok = got == want
    cases.append(ok)
    print(('PASS' if ok else 'FAIL'), name, '|', ' / '.join(got))


T = ["create table t (a int, b varchar(1))"]

# 1. The same failure three times gives the same error three times.
if only is None or "1" in only:
    got = run("alter table t alter b set default 'x', alter b to a", T)
    case('failing ALTER keeps its error', got, [got[0]] * 3)

# 2. Once the clash is gone, the same prepared statement goes through.
if only is None or "2" in only:
    got = run("alter table t alter b to c", T + ["alter table t add c int"],
              between={1: ["alter table t drop c"]})
    case('failing ALTER succeeds once fixed', got[:2], [got[0], 'ok'])

# 3. A prepared ALTER that succeeds runs again in later transactions.
if only is None or "3" in only:
    got = run("alter table t alter b set default 'x'", T)
    case('succeeding ALTER, 3 transactions', got, ['ok'] * 3)

# 4. It also sees columns changed by others in between.
if only is None or "4" in only:
    got = run("alter table t alter b set default 'x'", T,
              between={1: ["alter table t alter b to bb", "alter table t add b varchar(5)"]})
    case('succeeding ALTER after the column changed', got, ['ok'] * 3)

# 5. CREATE TABLE prepared once, table dropped, created again.
if only is None or "5" in only:
    got = run("create table n (x int)", [], between={1: ["drop table n"], 2: ["drop table n"]})
    case('CREATE TABLE after DROP', got, ['ok'] * 3)

# 6. CREATE VIEW prepared once, view dropped, created again.
if only is None or "6" in only:
    got = run("create view v as select a from t", T, between={1: ["drop view v"], 2: ["drop view v"]})
    case('CREATE VIEW after DROP', got, ['ok'] * 3)

# 7. CREATE OR ALTER VIEW runs as create, then as alter.
if only is None or "7" in only:
    got = run("create or alter view v as select a from t", T)
    case('CREATE OR ALTER VIEW 3 times', got, ['ok'] * 3)

# 8. Failing CREATE TABLE (duplicate column) keeps its error.
if only is None or "8" in only:
    got = run("create table n (x int, x int)", [])
    case('failing CREATE TABLE keeps its error', got, [got[0]] * 3)

# 9. The same through EXECUTE STATEMENT in a loop (PSQL reuses the prepared statement).
if only is None or "9" in only:
    got = run("execute block as declare i int = 0; begin while (i < 2) do begin "
              "begin execute statement 'alter table t alter b to c'; when any do begin end end "
              "if (i = 0) then execute statement 'alter table t drop c'; i = i + 1; end end",
              T + ["alter table t add c int"], times=1,
              after="select rdb$field_name from rdb$relation_fields where rdb$relation_name = 'T' order by 1")
    case('EXECUTE STATEMENT loop renames once the clash is gone', got, ['ok', 'A,C'])

print(f'{sum(cases)}/{len(cases)} passed')
