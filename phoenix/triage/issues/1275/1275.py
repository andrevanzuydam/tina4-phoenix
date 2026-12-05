"""#1275: REVOKE of a role by a user without ADMIN OPTION on it should fail, like GRANT does."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
from firebird.driver import connect  # noqa: E402
from fb import HOST, PASSWORD, USER, fresh_db, versions  # noqa: E402

con = fresh_db("1275")
print(f"-- {versions(con)}")
db = con.info.name
for sql in ["create or alter user tmp_1275_u1 password '123' using plugin Srp",
            "create or alter user tmp_1275_u2 password '456' using plugin Srp",
            "create role role_1", "create role role_2",
            "grant role_1 to user tmp_1275_u1 with admin option",
            "grant role_2 to user tmp_1275_u1",
            "grant role_2 to user tmp_1275_u2"]:
    con.execute_immediate(sql)
    con.commit()

def granted():
    cur = con.cursor()
    cur.execute("select trim(rdb$user) || ':' || trim(rdb$relation_name) from rdb$user_privileges "
                "where rdb$object_type = 13 and rdb$user starting 'TMP_1275' order by 1")
    rows = [r[0] for r in cur.fetchall()]
    con.commit()
    return rows

print("before:", granted())
with connect(f"{HOST}:{db}", user="tmp_1275_u1", password="123") as u1:
    for sql in ["grant role_2 to user tmp_1275_u2", "revoke role_2 from user tmp_1275_u2"]:
        try:
            u1.execute_immediate(sql)
            u1.commit()
            print(f"as TMP_1275_U1: {sql}: OK (no error)")
        except Exception as e:
            print(f"as TMP_1275_U1: {sql}: ERROR {' | '.join(l.strip() for l in str(e).splitlines())}")
print("after: ", granted())
con.execute_immediate("drop user tmp_1275_u1 using plugin Srp")
con.execute_immediate("drop user tmp_1275_u2 using plugin Srp")
con.commit()
con.drop_database()
