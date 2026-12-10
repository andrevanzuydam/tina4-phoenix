# OR-path cases: each query run with optimizer plan and natural plan
setup = """
create table cl (b integer, a numeric(18,1)); create index cl_ba on cl (b, a);
create table cd (b integer, a numeric(18,1)); create descending index cd_ba on cd (b, a);
create table ch (b integer, a numeric(38,1)); create index ch_ba on ch (b, a);
create table chd (b integer, a numeric(38,1)); create descending index chd_ba on chd (b, a);
create table cf (b integer, a double precision); create index cf_ba on cf (b, a);
create table ci (b integer, a integer); create index ci_ba on ci (b, a);
create table cn (b integer, a numeric(9,2)); create index cn_ba on cn (b, a);
create table c4 (b integer, a numeric(18,4)); create index c4_ba on c4 (b, a);
create table cbig (b integer, a bigint); create index cbig_ba on cbig (b, a);
create table s1 (a numeric(18,1)); create index s1_a on s1 (a);
create table m3 (b integer, a numeric(18,1), c integer); create index m3_bac on m3 (b, a, c);
commit;
"""
rows = {
 'cl': [(1,'0.5'),(2,'0.5'),(1,'0.0'),(2,'0.6'),(3,'0.5'),(1,'1.0'),(2,'-0.5')],
 'cd': [(1,'0.5'),(2,'0.5'),(1,'0.0'),(2,'0.6'),(3,'0.5'),(1,'1.0'),(2,'-0.5')],
 'ch': [(1,'0.5'),(2,'0.5'),(1,'0.0'),(2,'0.6'),(3,'0.5'),(1,'1.0'),(2,'-0.5')],
 'chd': [(1,'0.5'),(2,'0.5'),(1,'0.0'),(2,'0.6'),(3,'0.5'),(1,'1.0'),(2,'-0.5')],
 'cf': [(1,'0.5'),(2,'0.5'),(1,'0'),(2,'0.6'),(1,'1'),(2,'1.5')],
 'ci': [(1,'0'),(2,'1'),(1,'1'),(2,'2'),(3,'1')],
 'cn': [(1,'0.5'),(2,'0.5'),(1,'0.01'),(2,'0.02'),(1,'1')],
 'c4': [(1,'0.5'),(2,'0.5'),(1,'0'),(2,'1')],
 'cbig': [(1,'0'),(2,'1'),(1,'1'),(2,'2')],
 's1': [(None,'0.5'),(None,'0.6'),(None,'0.0'),(None,'1.0')],
}
out = [setup]
for t, rs in rows.items():
    for b, a in rs:
        out.append(f"insert into {t} values ({a});" if b is None else f"insert into {t} values ({b}, {a});")
out.append("insert into m3 values (1, 0.5, 1); insert into m3 values (2, 0.5, 1); insert into m3 values (1, 0.0, 1); insert into m3 values (2, 0.5, 2);")
out.append("commit;")
vals = ["0.5", "'0.5'", "0.55", "'0.55'", "0.45", "0.51", "'0.51'", "0.49", "'0.49'", "0.01", "'0.01'", "-0.01",
        "cast(0.5 as decfloat(16))", "cast(0.51 as decfloat(34))", "cast(0.5 as double precision)", "cast(0.51 as double precision)",
        "1.0000000000000000001", "'0.9999999999999999999999'", "99999999999999999", "'99999999999999999'", "0.96", "'1'", "1.5", "'1.5'"]
ops = ["=", "<", "<=", ">", ">="]
ors = ["(b = 1 or b = 2)", "(b = 2 or b = 1)", "(b = 1 or (b = 2 or b = 3))", "(b in (1, 2) or b = 3)"]
q = []
for t in ['cl','cd','ch','chd','cf','ci','cn','c4','cbig']:
    for v in vals:
        for op in ops:
            for o in ors:
                w = f"a {op} {v} and {o}"
                q.append((t, w))
    for o in ors:
        q.append((t, f"a in ('0.5', 0.55, '1') and {o}"))
        q.append((t, f"a between '0.01' and '0.96' and {o}"))
        q.append((t, f"a > '0.01' and a < '0.96' and {o}"))
for v in vals:
    for op in ops:
        q.append(('s1', f"a {op} {v} and (a < 0.7 or a > 0.9)"))
        q.append(('s1', f"(a {op} {v} or a = 1.0)"))
        q.append(('m3', f"a {op} {v} and c = 1 and (b = 1 or b = 2)"))
        q.append(('m3', f"a {op} {v} and (b = 1 or b = 2) and (c = 1 or c = 2)"))
out.append("set list off; set heading off;")
out.append("set echo on;")
for t, w in q:
    out.append(f"select count(*) from {t} where {w};")
    out.append(f"select count(*) from {t} where {w} plan ({t} natural);")
print("\n".join(out))
