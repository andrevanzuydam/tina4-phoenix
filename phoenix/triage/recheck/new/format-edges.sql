-- lost-format fix, edge cases. Expected (written first), each table A..H after the final reconnect:
--  A failed CREATE INDEX on an unknown column             -> format 2, 15 chars stored
--  B failed CREATE VIEW naming an unknown column of B      -> format 2, 15 chars stored
--  C failed CREATE PROCEDURE reading an unknown column     -> format 2, 15 chars stored
--  D two failed DDLs in a row, then a working index        -> format 2 (one new format, not 3)
--  E the ALTER itself fails at COMMIT (NOT NULL column over rows), its own transaction -> rolled back, format 1
--  F alter + failed DDL, then the transaction ROLLBACK     -> format 1, old type, 15 chars refused
--  G alter, failed DDL, a second ALTER of G                -> format 3 (master makes one format per ALTER), both changes
set autoddl off;
set list on;
create table a (id int, s varchar(10));
create table b (id int, s varchar(10));
create table c (id int, s varchar(10));
create table d (id int, s varchar(10));
create table e (id int, s varchar(10));
create table f (id int, s varchar(10));
create table g (id int, s varchar(10));
commit;
insert into a values (1,'a'); insert into b values (1,'a'); insert into c values (1,'a');
insert into d values (1,'a'); insert into d values (2,'a'); insert into e values (1,'a');
insert into f values (1,'a'); insert into f values (2,'a'); insert into g values (1,'a'); insert into g values (2,'a');
commit;
alter table a alter s type varchar(20);
create index a_x on a (nosuch);
alter table b alter s type varchar(20);
create view vb as select nosuch from b;
alter table c alter s type varchar(20);
set term ^;
create procedure pc returns (x int) as begin select nosuch from c into :x; suspend; end^
set term ;^
alter table d alter s type varchar(20);
create unique index d_s on d (s);
create index d_x on d (nosuch);
create index d_ok on d (id);
commit;
alter table e add n int not null;
commit;
rollback;
alter table f alter s type varchar(20);
create unique index f_s on f (s);
rollback;
alter table g alter s type varchar(20);
create unique index g_s on g (s);
alter table g add n2 int;
commit;
connect '/tmp/red.fdb' user SYSDBA;
set list on;
select trim(rdb$relation_name) t, rdb$format from rdb$relations where rdb$relation_name in ('A','B','C','D','E','F','G') order by 1;
select trim(r.rdb$relation_name) t, count(*) as formats from rdb$formats f join rdb$relations r on r.rdb$relation_id = f.rdb$relation_id where r.rdb$relation_name in ('A','B','C','D','E','F','G') group by 1 order by 1;
insert into a values (3, '123456789012345');
insert into b values (3, '123456789012345');
insert into c values (3, '123456789012345');
insert into d values (3, '123456789012345');
insert into f values (3, '123456789012345');
insert into g (id, s, n2) values (3, '123456789012345', 7);
select (select count(*) from a) a, (select count(*) from b) b, (select count(*) from c) c, (select count(*) from d) d, (select count(*) from f) f, (select count(*) from g) g from rdb$database;
