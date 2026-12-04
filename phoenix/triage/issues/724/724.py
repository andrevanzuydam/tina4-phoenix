"""#724: after ALTER TABLE ADD, the second full-table UPDATE was much slower than the first (1.5: 50 s, then 8-18 min)."""
import sys, time
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
from fb import fresh_db, versions  # noqa: E402

ROWS = 500_000
con = fresh_db("724")
print(f"-- {versions(con)}, {ROWS:,} rows")
cur = con.cursor()
cur.execute("""create table test1 (name varchar(20), surname varchar(20), email varchar(50),
    web varchar(50), address1 varchar(50), address2 varchar(50), city varchar(20),
    country varchar(20), description blob sub_type 1)""")
con.commit()
cur.execute(f"""execute block as declare i int = 0; begin
    while (i < {ROWS}) do begin
      insert into test1 (name, surname, email, web, address1, address2, city, country)
      values ('name' || :i, 'surname' || :i, 'e' || :i || '@x.y', 'w' || :i, 'a1', 'a2', 'city', 'country');
      i = i + 1;
    end end""")
con.commit()
cur.execute("alter table test1 add newname varchar(15), add newsurname varchar(15), add unitednames varchar(30)")
con.commit()
sql = "update test1 set newname = name, newsurname = surname, unitednames = name || surname"
for n in (1, 2, 3):
    t = time.monotonic(); cur.execute(sql); con.commit()
    print(f"update {n}: {time.monotonic() - t:6.2f} s")
con.drop_database()
