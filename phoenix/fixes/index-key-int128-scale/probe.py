import itertools
cols = {"bi":"bigint","n180":"numeric(18,0)","n380":"numeric(38,0)","i":"integer","si":"smallint","n42":"numeric(4,2)","n92":"numeric(9,2)","n181":"numeric(18,1)","n382":"numeric(38,2)"}
rows = {"bi":[4,5,6],"n180":[4,5,6],"n380":[4,5,6],"i":[4,5,6],"si":[4,5,6],"n42":["-0.08","-0.07","-0.06"],"n92":["-0.08","-0.07","-0.06"],"n181":["0.4","0.5","0.6"],"n382":["-0.08","-0.07","-0.06"]}
mid = {"bi":"5","n180":"5","n380":"5","i":"5","si":"5","n42":"-0.07","n92":"-0.07","n181":"0.5","n382":"-0.07"}
vt = ["numeric(38,25)","numeric(38,38)","numeric(18,10)","numeric(18,17)","decfloat(34)","numeric(38,10)"]
print("set list off; set heading off;")
for c,t in cols.items():
  for d in ("asc","desc"):
    tb=f"{c}_{d}"; print(f"create table {tb} (v {t}); create {'descending ' if d=='desc' else ''}index {tb}_i on {tb} (v); commit;")
    for r in rows[c]: print(f"insert into {tb} values ({r});")
    print("commit;")
for c in cols:
  for d in ("asc","desc"):
    tb=f"{c}_{d}"
    for v in vt:
      for op in ("<","<=","=",">=",">"):
        x=f"cast({mid[c]} as {v})"
        print(f"select '{tb} {v} {op}', (select count(*) from {tb} where v {op} {x}), (select count(*) from {tb} where v+0 {op} {x}) from rdb$database;")
