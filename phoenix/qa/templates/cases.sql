-- Self-checking cases. Fill in "want" and "pred" BEFORE the first run:
--   want = the right result, from the docs or the reporter - never copied from an engine's output
--   pred = what your theory of the cause says the UNFIXED engine does: ok, or BAD
-- A pred that doesn't come true on the unfixed engine means the theory is wrong or incomplete: stop and explain it.
-- Include controls that must stay ok, and one case the theory says should fail that nobody has reported.
-- Run: MASTER=<engine> phoenix/qa/old-red.sh cases.sql 3.0.14 4.0.7 5.0.4 master
-- A worked example: phoenix/fixes/suspend-in-handler/jumps.sql
create sequence s; create table log (n bigint, c varchar(4), w varchar(30));
create table cases (c varchar(4), pred varchar(3), want varchar(100), what varchar(80));
commit;
insert into cases values ('c01', 'ok', 'h', 'control: ...');
insert into cases values ('c02', 'BAD', 'h', 'the reported case');
commit;
set term ^;
create procedure note (c varchar(4), w varchar(30)) as begin insert into log values (next value for s, :c, :w); end^
create procedure c01 as begin execute procedure note('c01', 'h'); end^
create procedure c02 as begin execute procedure note('c02', 'h'); end^
set term ;^
commit;
set term ^;
execute block as declare c varchar(4); begin
  for select c from cases order by c into c do
  begin
    execute statement 'execute procedure ' || c;
    when any do execute procedure note(c, 'ERROR');
  end
end^
set term ;^
commit;
set list off; set heading off;
select r.c || ' pred=' || rpad(r.pred, 3) || ' ' || iif(r.got = r.want, 'ok ', 'BAD')
  || iif(iif(r.got = r.want, 'ok', 'BAD') = r.pred, '', '  <-- not as predicted')
  || iif(r.got = r.want, '', '  want [' || r.want || '] got [' || r.got || ']') || '  ' || r.what
from (select k.*, coalesce((select cast(list(w, ' ') as varchar(200)) from (select w from log l where l.c = k.c order by n)), '') got from cases k) r
order by r.c;
