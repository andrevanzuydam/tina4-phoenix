create database 'r.fdb'; create exception e1 'E1'; create table src (id int); commit;
insert into src values (1); insert into src values (2); insert into src values (3); commit;
set list on; set term ^;
create procedure s4 returns (id int, t varchar(20)) as begin
  for select id from src order by id into :id do begin
    begin
      if (mod(id, 2) = 1) then exception e1;
      t = 'fine'; suspend;
      when exception e1 do begin t = 'handled'; suspend; end
    end
  end
end^
set term ;^
commit;
select id, t from s4;
select 'alive' a from rdb$database;
