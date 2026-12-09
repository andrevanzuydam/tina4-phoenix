import itertools
T=["smallint","numeric(4,1)","integer","numeric(9,2)","bigint","numeric(18,2)","numeric(18,5)","numeric(38,0)","numeric(38,2)","decfloat","double precision"]
out=[]
for i,t in enumerate(T):
    out.append(f"create table t{i} (id integer, c {t});")
out.append("commit;")
for i,t in enumerate(T):
    for v in ["1","2.5","3","null","4"]:
        if v=="2.5" and t in("smallint","integer","bigint","numeric(38,0)"): v="2"
        out.append(f"insert into t{i} values (1,{v});")
out.append("commit;\nset explain on;\nset list on;")
n=len(T)
for i,j,k in itertools.product(range(n),repeat=3):
    if len({i,j,k})<3: continue
    out.append(f"select 'Q{i}_{j}_{k}' q, count(*) from t{i} a join t{j} b on a.c = b.c join t{k} c on b.c = c.c;")
    out.append(f"select 'L{i}_{j}_{k}' q, count(*) from t{i} a left join t{j} b on a.c = b.c left join t{k} c on b.c = c.c;")
    out.append(f"select 'S{i}_{j}_{k}' q, count(*) from t{i} a where exists (select * from t{j} b join t{k} c on b.c = c.c where b.c = a.c);")
print("\n".join(out))
