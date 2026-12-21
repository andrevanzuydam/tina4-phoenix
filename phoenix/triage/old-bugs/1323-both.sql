create exception e1 'E1'; create table log (n int, who varchar(20)); create sequence s; commit;
set term ^;
execute block as begin
  exception e1;
  when exception e1 do insert into log values (next value for s, 'specific');
  when any do insert into log values (next value for s, 'any');
end^
execute block as begin
  exception e1;
  when any do insert into log values (next value for s, 'any first');
  when exception e1 do insert into log values (next value for s, 'specific second');
end^
execute block as declare x int; begin
  x = 1 / 0;
  when sqlstate '22012' do insert into log values (next value for s, 'sqlstate');
  when gdscode arith_except do insert into log values (next value for s, 'gdscode');
  when any do insert into log values (next value for s, 'any after 1/0');
end^
execute block returns (t varchar(20)) as begin
  exception e1;
  when exception e1 do begin t = 'one row'; suspend; end
end^
execute block returns (t varchar(20)) as begin
  exception e1;
  when exception e1 do begin t = 'row 1'; suspend; t = 'row 2'; suspend; end
  when any do t = 'no suspend here';
end^
set term ;^
select who from log order by n;
