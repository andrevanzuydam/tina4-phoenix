create exception e1 'E1'; commit;
set term ^;
execute block returns (t varchar(20)) as begin
  exception e1;
  when exception e1 do begin t = 'handled'; suspend; end
  when any do t = 'any';
end^
create function f returns int as begin
  begin
    exception e1;
    when exception e1 do return 1;
    when any do begin end
  end
  return 2;
end^
set term ;^
commit;
select f() from rdb$database;
