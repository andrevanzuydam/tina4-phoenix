create database 'case3.fdb';
create exception e1 'E1'; create exception e2 'E2'; create sequence s; create table log (n int, w varchar(40)); commit;
set term ^;
create procedure note (w varchar(40)) as begin insert into log values (next value for s, :w); end^
create procedure p_exit as begin
  begin
    exception e1;
    when exception e1 do exit;
    when any do execute procedure note('exit: any');
  end
  execute procedure note('exit: AFTER EXIT');
end^
create procedure p_leave as declare i int = 0; begin
  while (i < 2) do begin
    i = i + 1;
    begin
      exception e1;
      when exception e1 do leave;
      when any do execute procedure note('leave: any');
    end
    execute procedure note('leave: AFTER LEAVE');
  end
  execute procedure note('leave: end');
end^
create procedure p_continue as declare i int = 0; begin
  while (i < 2) do begin
    i = i + 1;
    begin
      exception e1;
      when exception e1 do continue;
      when any do execute procedure note('continue: any');
    end
    execute procedure note('continue: AFTER CONTINUE');
  end
  execute procedure note('continue: end');
end^
-- EXIT was lost, its flag was not: the next block's handler is skipped
create procedure p_later as begin
  begin
    exception e1;
    when exception e1 do exit;
    when any do begin end
  end
  begin
    exception e2;
    when any do execute procedure note('later: handled');
  end
end^
set term ;^
commit; set heading off;
execute procedure p_exit;
execute procedure p_leave;
execute procedure p_continue;
execute procedure p_later;
select 'log: ' || w from log order by n;
