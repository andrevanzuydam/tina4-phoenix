#!/usr/bin/env python3
"""300,000 PSQL lookups on an INTEGER index with a NUMERIC(18,2) or NUMERIC(38,2) value,
master and the fix interleaved, embedded isql, elapsed measured inside the engine."""
import os, subprocess, statistics, sys, tempfile
E = os.path.expanduser("~/projects/phoenix-engines/")
ENG = {n: E + d for n, d in (a.split("=") for a in (sys.argv[2:] or ["master=ikr-m", "fix=ikr6"]))}
RUNS = int(sys.argv[1]) if len(sys.argv) > 1 else 16
SETUP = """create database '{db}' user SYSDBA;
create table t (v integer); create index t_v on t (v);
set term ^; execute block as declare i int = 0; begin while (i < 10000) do begin insert into t values (:i); i = i + 1; end end^ set term ;^
commit;
"""
BLOCK = """set term ^;
execute block returns (ms bigint) as
  declare i int = 0; declare n int; declare t0 timestamp; declare x {typ};
begin
  t0 = cast('now' as timestamp);
  while (i < 300000) do begin
    x = mod(i, 10000) + 0.25;
    select count(*) from t where v < :x and v > :x - 2 into n;
    i = i + 1;
  end
  ms = datediff(millisecond from t0 to cast('now' as timestamp)); suspend;
end^
set term ;^
"""
def isql(eng, sql, db=None):
    env = {k: v for k, v in os.environ.items() if k != "FIREBIRD_BOOT_BUILD"}
    env.update(FIREBIRD=eng, ISC_USER="SYSDBA")
    args = [f"{eng}/bin/isql", "-q"] + ([db] if db else [])
    return subprocess.run(args, input=sql, capture_output=True, text=True, env=env).stdout
tmp = tempfile.mkdtemp()
dbs = {}
for name, eng in ENG.items():
    dbs[name] = f"{tmp}/{name}.fdb"; isql(eng, SETUP.format(db=dbs[name]))
res = {(n, t): [] for n in ENG for t in ("numeric(18,2)", "numeric(38,2)")}
for r in range(RUNS):
    for typ in ("numeric(18,2)", "numeric(38,2)"):
        for name in (list(ENG) if r % 2 == 0 else list(reversed(list(ENG)))):
            out = isql(ENG[name], BLOCK.format(typ=typ), dbs[name])
            res[(name, typ)].append(int(out.split()[-1]) / 1000)
for (n, t), v in res.items():
    print(f"{n:6} {t}: min {min(v):.2f} s  median {statistics.median(v):.2f} s  max {max(v):.2f} s  ({len(v)} runs)")
