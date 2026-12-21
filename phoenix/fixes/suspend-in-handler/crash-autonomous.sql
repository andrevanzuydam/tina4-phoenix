create exception e1 'E1'; create exception e2 'E2'; create sequence s; create table log (id int, w varchar(20)); commit;
set term ^;
create procedure p as begin
  begin
    exception e1;
    when exception e1 do begin
      in autonomous transaction do begin
        begin exception e2; when any do insert into log values (next value for s, 'n'); end
        insert into log values (next value for s, 'r');
      end
      insert into log values (next value for s, 'h end');
    end
    when any do insert into log values (next value for s, 'any');
  end
  insert into log values (next value for s, 'after');
end^
set term ;^
commit;
execute procedure p;
commit;
select w from log order by id;
select 'alive' s from rdb$database;
