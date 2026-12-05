"""#582: a parameter compared with a VARCHAR(10) column fails when the value is longer than 10."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
from fb import fresh_db, versions  # noqa: E402

con = fresh_db("582")
print(f"-- {versions(con)}")
cur = con.cursor()
cur.execute("create table atable (name varchar(10))")
con.commit()
cur.execute("insert into atable values ('a_big_name')")
con.commit()
for op, value in [("=", "a_big_name"), ("=", "a_bigger_name"), ("like", "a_bigger_name%"), ("containing", "a_bigger_name")]:
    try:
        rows = cur.execute(f"select count(*) from atable where name {op} ?", [value]).fetchone()[0]
        print(f"name {op} ? with {value!r:18} ({len(value)} chars): {rows} row(s)")
    except Exception as e:
        print(f"name {op} ? with {value!r:18} ({len(value)} chars): ERROR {' | '.join(l.strip() for l in str(e).splitlines())}")

cur.close()
con.drop_database()
