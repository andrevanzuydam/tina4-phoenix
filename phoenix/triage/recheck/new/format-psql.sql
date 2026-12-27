-- lost-format in PSQL (written first). Expected with the fix:
--  K: EXECUTE BLOCK runs ALTER TYPE then a failing unique index through EXECUTE STATEMENT, catches the error, commits -> format 2, wide value stored
--  L: the same block re-raises, so the block fails and its work is undone -> format 1, old type
set list on;
create table k (id int, s varchar(10));
create table l (id int, s varchar(10));
commit;
insert into k values (1,'a'); insert into k values (2,'a');
insert into l values (1,'a'); insert into l values (2,'a');
commit;
set term ^;
execute block as
begin
  execute statement 'alter table k alter s type varchar(20)';
  begin
    execute statement 'create unique index k_s on k (s)';
  when any do
    begin
    end
  end
end^
commit^
execute block as
begin
  execute statement 'alter table l alter s type varchar(20)';
  execute statement 'create unique index l_s on l (s)';
end^
commit^
set term ;^
connect '/tmp/red.fdb' user SYSDBA;
set list on;
select trim(rdb$relation_name) t, rdb$format from rdb$relations where rdb$relation_name in ('K','L') order by 1;
insert into k values (3, '123456789012345');
insert into l values (3, '123456789012345');
select (select count(*) from k) k, (select count(*) from l) l from rdb$database;
