create database 'case1.fdb';
create exception e1 'E1'; create exception e2 'E2'; create sequence s; create table log (n int, w varchar(40)); commit;
set term ^;
create procedure note (w varchar(40)) as begin insert into log values (next value for s, :w); end^
-- the first handler raises, the OUTER handler suspends inside the inner block's loop
create procedure outer_suspends returns (r varchar(40)) as begin
  begin
    exception e1;
    when exception e1 do exception e2;
    when any do begin r = 'inner any'; suspend; end
  end
  when exception e2 do begin r = 'outer row 1'; suspend; r = 'outer row 2'; suspend; end
end^
-- the error context must survive the fetch
create procedure ctx returns (r varchar(40)) as declare i int; begin
  i = 1/0;
  when gdscode arith_except do begin
    r = 'before ' || gdscode || ' ' || sqlstate; suspend;
    r = 'after ' || gdscode || ' ' || sqlstate; suspend;
  end
  when any do begin r = 'any'; suspend; end
end^
-- rethrow after the fetch
create procedure rethrow returns (r varchar(40)) as begin
  begin
    exception e1;
    when exception e1 do begin r = 'inner row'; suspend; exception; end
    when any do begin r = 'inner any'; suspend; end
  end
  when exception e1 do begin r = 'outer got e1'; suspend; end
end^
-- SUSPEND, then EXIT
create procedure exits returns (r varchar(40)) as begin
  begin
    exception e1;
    when exception e1 do begin r = 'row, then exit'; suspend; exit; end
    when any do begin r = 'any'; suspend; end
  end
  r = 'after exit'; suspend;
end^
-- three handlers, only WHEN ANY can run after an earlier match
create procedure three returns (r varchar(40)) as begin
  exception e1;
  when exception e1 do execute procedure note('three: first');
  when sqlcode -836 do begin r = 'three: second'; suspend; end
  when any do begin r = 'three: any'; suspend; end
end^
-- does the second handler's body ever run?
create procedure second_body returns (r varchar(40)) as begin
  begin
    exception e1;
    when exception e1 do begin r = 'second: row'; suspend; execute procedure note('second: after suspend'); end
    when any do execute procedure note('second: any');
  end
  execute procedure note('second: after block');
end^
-- a FOR loop with SUSPEND inside the handler
create procedure loops returns (r varchar(40)) as declare i int = 0; declare k int; begin
  while (i < 2) do begin
    i = i + 1;
    begin
      exception e1;
      when exception e1 do
        for select 1 from rdb$database union all select 2 from rdb$database into k do begin r = 'loops ' || i || '/' || k; suspend; end
      when any do begin r = 'any'; suspend; end
    end
  end
end^
set term ;^
commit; set heading off;
select r from outer_suspends;
select r from ctx;
select r from rethrow;
select r from exits;
select r from three;
select r from second_body;
select r from loops;
select first 1 r from loops;
select 'log: ' || w from log order by n;
delete from log;
execute procedure second_body;
select 'log: ' || w from log order by n;
