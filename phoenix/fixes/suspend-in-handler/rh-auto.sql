create database 'r.fdb'; create exception e1 'E1'; commit;
set list on; set term ^;
create procedure a1 returns (t varchar(20)) as begin
  in autonomous transaction do begin
    exception e1;
    when exception e1 do begin t = 'inner'; exception; end
  end
  when exception e1 do begin t = 'single outer'; suspend; end
end^
create procedure a2 returns (t varchar(20)) as begin
  in autonomous transaction do exception e1;
  when exception e1 do begin t = 'no inner'; suspend; end
end^
create procedure a3 returns (t varchar(20)) as begin
  begin
    exception e1;
    when exception e1 do begin t = 'inner'; exception; end
  end
  when exception e1 do begin t = 'no autonomous'; suspend; end
end^
set term ;^
commit;
select t from a3; select t from a2; select t from a1;
select 'alive' a from rdb$database;
