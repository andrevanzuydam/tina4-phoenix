create database 'r.fdb' default character set utf8;
create exception e1 'E1'; create exception e2 'E2'; create table log (n int, who varchar(30)); create sequence s; create table src (id int); commit;
insert into src values (1); insert into src values (2); insert into src values (3); commit;
set list on; set count on;
set term ^;
create procedure note (w varchar(30)) as begin insert into log values (next value for s, :w); end^
create procedure p1 returns (t varchar(20)) as begin
  exception e1;
  when exception e1 do begin t = 'p1 specific'; suspend; end
  when any do begin t = 'p1 any'; suspend; end
end^
create procedure p2 returns (t varchar(20)) as begin
  exception e1;
  when exception e1 do begin t = 'p2 row 1'; suspend; t = 'p2 row 2'; suspend; execute procedure note('p2 after suspends'); end
  when any do execute procedure note('p2 any');
end^
create procedure p3 returns (t varchar(20)) as begin
  in autonomous transaction do begin
    exception e1;
    when exception e1 do begin t = 'inner'; exception; end
  end
  when exception e1 do begin t = 'p3 specific'; suspend; end
  when any do begin t = 'p3 any'; suspend; end
end^
create procedure p4 returns (id int, t varchar(20)) as begin
  for select id from src order by id into :id do begin
    begin
      if (mod(id, 2) = 1) then exception e1;
      t = 'p4 fine'; suspend;
      when exception e1 do begin t = 'p4 handled'; suspend; end
      when any do begin t = 'p4 any'; suspend; end
    end
  end
  t = 'p4 end'; suspend;
end^
create procedure p5 returns (t varchar(20)) as begin
  exception e1;
  when exception e1 do execute procedure note('p5 specific');
  when any do begin execute procedure note('p5 any'); t = 'p5 any'; suspend; end
end^
create procedure p6 returns (t varchar(20)) as begin
  begin
    insert into src values (99);
    exception e1;
    when exception e1 do begin t = 'p6 row'; suspend; exception e2; end
    when any do begin t = 'p6 any'; suspend; end
  end
  when exception e2 do begin t = 'p6 outer'; suspend; end
end^
create procedure p7 as declare t varchar(20); begin
  for select t from p1 into :t do execute procedure note('p7 got ' || t);
  execute procedure note('p7 done');
end^
set term ;^
commit;
select 'p1' p, t from p1;
select 'p2' p, t from p2;
select 'p3' p, t from p3;
select 'p4' p, id, t from p4;
select 'p5' p, t from p5;
select 'p6' p, t from p6;
execute procedure p7;
execute procedure p1;
select count(*) src_rows from src;
select who from log order by n;
commit;
select 'alive' a from rdb$database;
