create database '/tmp/triage-4858.fdb' user sysdba;
set list on;
-- 4858
recreate table t (id int primary key, x int, y int, z int, constraint t_unq_x_x unique (x, y));
insert into t values (1, 1, 1, 10);
commit;
set term ^;
create or alter procedure p (a_x int, a_y int, a_z int) returns (id int, dbkey char(8) character set octets, new_z int)
as
begin
  update t set z = z + :a_z where x = :a_x and y = :a_y
  returning id, z, rdb$db_key into id, new_z, dbkey;
  suspend;
end^
set term ;^
commit;
select id, new_z, octet_length(dbkey) dbkey_length from p(1, 1, 5);
