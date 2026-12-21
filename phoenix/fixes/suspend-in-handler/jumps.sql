-- Self-checking. "want" is the right result; "pred" is what the theory says an unfixed engine does:
-- ok = already right, BAD = wrong. A pred that doesn't come true on an unfixed engine kills the theory.
create exception e1 'E1'; create exception e2 'E2';
create sequence s; create table log (n bigint, c varchar(4), w varchar(20));
create table cases (c varchar(4), pred varchar(3), want varchar(60), what varchar(60));
create table src (id int); create table tr (id int, x int);
commit;
insert into src values (1); insert into src values (2); insert into src values (3);
insert into cases values ('c01', 'ok',  'before h',        'one handler, EXIT');
insert into cases values ('c02', 'BAD', 'before h',        'EXIT, then WHEN ANY');
insert into cases values ('c03', 'BAD', 'h end',           'LEAVE, then WHEN ANY');
insert into cases values ('c04', 'BAD', 'h h end',         'CONTINUE, then WHEN ANY');
insert into cases values ('c05', 'ok',  'h handled',       'LEAVE lost in WHILE: its own final LEAVE clears the flag');
insert into cases values ('c06', 'ok',  'any',             'WHEN ANY first and EXIT, specific one second');
insert into cases values ('c07', 'ok',  'h',               'EXIT, second handler for the same exception');
insert into cases values ('c08', 'ok',  'h any after',     'no jump: both run (issue 3643), must not change');
insert into cases values ('c09', 'ok',  'h any',           'EXIT in the last handler that matches');
insert into cases values ('c10', 'BAD', 'h ret=1',         'RETURN in a function, then WHEN ANY');
insert into cases values ('c11', 'BAD', 'h x=1',           'EXIT in a trigger, then WHEN ANY');
insert into cases values ('c12', 'BAD', 'h end',           'LEAVE an outer label');
insert into cases values ('c13', 'BAD', 'n',               'EXIT from a block nested in the handler');
insert into cases values ('c14', 'ok',  'in hend any after','LEAVE a loop inside the handler: jump ends there');
insert into cases values ('c15', 'BAD', '1 h end',         'LEAVE a FOR SELECT');
insert into cases values ('c16', 'BAD', 'h',               'EXIT inside an autonomous transaction');
insert into cases values ('c17', 'BAD', 'before h before h','c02 called twice');
insert into cases values ('c18', 'BAD', 'h handled',       'LEAVE lost in FOR SELECT, then the next error');
-- second round, from review 2: a handler with a nested block that handled its own error, and a handler that raises
insert into cases values ('c19', 'BAD', 'h n r',           'nested handled error, then EXIT');
insert into cases values ('c20', 'BAD', 'h n ret=1',       'nested handled error, then RETURN');
insert into cases values ('c21', 'BAD', 'row1 row2',       'nested handled error, then two SUSPENDs');
insert into cases values ('c22', 'BAD', 'o end',           'handler raises, outer block handles it');
insert into cases values ('c23', 'BAD', 'h n r any after', 'nested handled error, normal end: issue 3643 says any');
insert into cases values ('c24', 'BAD', 'c2 c2 end',       'handler raises, outer handler ends, in a loop');
insert into cases values ('c25', 'ok',  'h n any after',   'nested block without an error, normal end');
insert into cases values ('c26', 'ok',  'h ERROR',         'handler raises and nobody handles it');
commit;
set term ^;
create procedure note (c varchar(4), w varchar(20)) as begin insert into log values (next value for s, :c, :w); end^
create procedure c01 as begin
  begin execute procedure note('c01','before'); exception e1; when exception e1 do begin execute procedure note('c01','h'); exit; end end
  execute procedure note('c01','after'); end^
create procedure c02 (c varchar(4) = 'c02') as begin
  begin execute procedure note(c,'before'); exception e1; when exception e1 do begin execute procedure note(c,'h'); exit; end
    when any do execute procedure note(c,'any'); end
  execute procedure note(c,'after'); end^
create procedure c03 as declare i int = 0; begin
  while (i < 2) do begin i = i + 1;
    begin exception e1; when exception e1 do begin execute procedure note('c03','h'); leave; end when any do execute procedure note('c03','any'); end
    execute procedure note('c03','after'); end
  execute procedure note('c03','end'); end^
create procedure c04 as declare i int = 0; begin
  while (i < 2) do begin i = i + 1;
    begin exception e1; when exception e1 do begin execute procedure note('c04','h'); continue; end when any do execute procedure note('c04','any'); end
    execute procedure note('c04','after'); end
  execute procedure note('c04','end'); end^
create procedure c05 as declare i int = 0; begin
  while (i < 1) do begin i = i + 1;
    begin exception e1; when exception e1 do begin execute procedure note('c05','h'); leave; end when any do begin end end
  end
  begin exception e2; when any do execute procedure note('c05','handled'); end end^
create procedure c06 as begin
  begin exception e1; when any do begin execute procedure note('c06','any'); exit; end when exception e1 do execute procedure note('c06','h'); end
  execute procedure note('c06','after'); end^
create procedure c07 as begin
  begin exception e1; when exception e1 do begin execute procedure note('c07','h'); exit; end when exception e1 do execute procedure note('c07','second'); end
  execute procedure note('c07','after'); end^
create procedure c08 as begin
  begin exception e1; when exception e1 do execute procedure note('c08','h'); when any do execute procedure note('c08','any'); end
  execute procedure note('c08','after'); end^
create procedure c09 as begin
  begin exception e1; when exception e1 do execute procedure note('c09','h'); when any do begin execute procedure note('c09','any'); exit; end end
  execute procedure note('c09','after'); end^
create function f10 returns int as begin
  begin exception e1; when exception e1 do begin execute procedure note('c10','h'); return 1; end when any do execute procedure note('c10','any'); end
  return 2; end^
create procedure c10 as declare r int; begin r = f10(); execute procedure note('c10','ret=' || r); end^
create trigger tr_bi for tr before insert as begin
  begin exception e1; when exception e1 do begin execute procedure note('c11','h'); exit; end when any do execute procedure note('c11','any'); end
  new.x = 99; end^
create procedure c11 as declare x int; begin insert into tr values (1, 1) returning x into x; execute procedure note('c11','x=' || x); end^
create procedure c12 as declare i int = 0; declare j int; begin
  outer_loop: while (i < 2) do begin i = i + 1; j = 0;
    while (j < 2) do begin j = j + 1;
      begin exception e1; when exception e1 do begin execute procedure note('c12','h'); leave outer_loop; end when any do execute procedure note('c12','any'); end
      execute procedure note('c12','after'); end
  end
  execute procedure note('c12','end'); end^
create procedure c13 as begin
  begin exception e1;
    when exception e1 do begin
      begin exception e2; when any do begin execute procedure note('c13','n'); exit; end end
      execute procedure note('c13','hend'); end
    when any do execute procedure note('c13','any'); end
  execute procedure note('c13','after'); end^
create procedure c14 as begin
  begin exception e1;
    when exception e1 do begin while (1 = 1) do begin execute procedure note('c14','in'); leave; end execute procedure note('c14','hend'); end
    when any do execute procedure note('c14','any'); end
  execute procedure note('c14','after'); end^
create procedure c15 as declare id int; begin
  for select id from src order by id into id do begin
    execute procedure note('c15', id);
    begin exception e1; when exception e1 do begin execute procedure note('c15','h'); leave; end when any do execute procedure note('c15','any'); end
    execute procedure note('c15','after'); end
  execute procedure note('c15','end'); end^
create procedure c16 as begin
  in autonomous transaction do begin
    begin exception e1; when exception e1 do begin execute procedure note('c16','h'); exit; end when any do execute procedure note('c16','any'); end
    execute procedure note('c16','after in'); end
  execute procedure note('c16','after'); end^
create procedure c18 as declare id int; begin
  for select id from src where id = 1 into id do
    begin exception e1; when exception e1 do begin execute procedure note('c18','h'); leave; end when any do begin end end
  begin exception e2; when any do execute procedure note('c18','handled'); end end^
create procedure c19 as begin
  begin exception e1; when exception e1 do begin execute procedure note('c19','h'); begin exception e2; when any do execute procedure note('c19','n'); end execute procedure note('c19','r'); exit; end
    when any do execute procedure note('c19','any'); end
  execute procedure note('c19','after'); end^
create function f20 returns int as begin
  begin exception e1; when exception e1 do begin execute procedure note('c20','h'); begin exception e2; when any do execute procedure note('c20','n'); end return 1; end
    when any do execute procedure note('c20','any'); end
  return 2; end^
create procedure c20 as declare r int; begin r = f20(); execute procedure note('c20','ret=' || r); end^
create procedure p21 returns (t varchar(20)) as begin
  exception e1; when exception e1 do begin begin exception e2; when any do begin end end t = 'row1'; suspend; t = 'row2'; suspend; end
  when any do begin t = 'any'; suspend; end end^
create procedure c21 as declare t varchar(20); begin for select t from p21 into t do execute procedure note('c21', t); end^
create procedure c22 as begin
  begin
    begin exception e1; when exception e1 do exception e2; when any do execute procedure note('c22','any'); end
    execute procedure note('c22','inside');
    when exception e2 do execute procedure note('c22','o');
  end
  execute procedure note('c22','end'); end^
create procedure c23 as begin
  begin exception e1; when exception e1 do begin execute procedure note('c23','h'); begin exception e2; when any do execute procedure note('c23','n'); end execute procedure note('c23','r'); end
    when any do execute procedure note('c23','any'); end
  execute procedure note('c23','after'); end^
create procedure c24 as declare i int = 0; begin
  while (i < 2) do begin i = i + 1;
    begin
      begin exception e1; when exception e1 do begin execute procedure note('c24','h'); exception e2; end when any do execute procedure note('c24','any'); end
      execute procedure note('c24','inside');
      when exception e2 do execute procedure note('c24','c2');
    end
  end
  execute procedure note('c24','end'); end^
create procedure c25 as begin
  begin exception e1; when exception e1 do begin execute procedure note('c25','h'); begin execute procedure note('c25','n'); when any do execute procedure note('c25','bad'); end end
    when any do execute procedure note('c25','any'); end
  execute procedure note('c25','after'); end^
create procedure c26 as begin
  begin exception e1; when exception e1 do begin in autonomous transaction do execute procedure note('c26','h'); exception e2; end
    when any do execute procedure note('c26','any'); end
  execute procedure note('c26','after'); end^
create procedure c17 as begin execute procedure c02('c17'); execute procedure c02('c17'); end^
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
