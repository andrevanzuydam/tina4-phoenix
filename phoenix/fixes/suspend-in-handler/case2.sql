create database 'case2.fdb';
create exception e1 'E1'; create exception e2 'E2'; create table t (id int); commit;
set term ^;
create procedure one_handler returns (r varchar(30)) as begin
  begin
    exception e1;
    when exception e1 do begin r = 'one: row'; suspend; insert into t values (9); exception e2; end
  end
  when exception e2 do begin r = 'one: outer'; suspend; end
end^
create procedure two_handlers returns (r varchar(30)) as begin
  begin
    exception e1;
    when exception e1 do begin r = 'two: row'; suspend; insert into t values (9); exception e2; end
    when any do begin r = 'two: any'; suspend; end
  end
  when exception e2 do begin r = 'two: outer'; suspend; end
end^
create procedure in_body returns (r varchar(30)) as begin
  begin
    r = 'body: row'; suspend; insert into t values (9); exception e2;
  end
  when exception e2 do begin r = 'body: outer'; suspend; end
end^
create procedure no_suspend returns (r varchar(30)) as begin
  begin
    exception e1;
    when exception e1 do begin insert into t values (9); exception e2; end
  end
  when exception e2 do begin r = 'none: outer'; suspend; end
end^
-- for a DEBUG build: a nested block is suspended inside the handler and fails after the fetch
create procedure nested_block returns (r varchar(30)) as begin
  exception e1;
  when exception e1 do begin
    begin
      r = 'nested: row'; suspend; insert into t values (9); exception e2;
      when exception e2 do begin r = 'nested: handled'; suspend; end
    end
  end
  when any do begin r = 'nested: any'; suspend; end
end^
set term ;^
commit; set heading off;
select r from one_handler;  select 'rows left: ' || count(*) from t; rollback;
select r from two_handlers; select 'rows left: ' || count(*) from t; rollback;
select r from in_body;      select 'rows left: ' || count(*) from t; rollback;
select r from no_suspend;   select 'rows left: ' || count(*) from t; rollback;
select r from nested_block; select 'rows left: ' || count(*) from t; rollback;
