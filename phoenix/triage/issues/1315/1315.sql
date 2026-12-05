-- #1315: a trigger inserts into TEST2 without a column list; adding a column to TEST2 breaks it.
-- Is the ALTER refused because of the dependency, or does the trigger fail later?
create table test1 (id varchar(20) not null primary key, v int);
create table test2 (id varchar(20) not null primary key, v int);
commit;
set term ^ ;
create trigger test1_bi for test1 before insert as
begin
  insert into test2 values (new.id, new.v);
end^
set term ; ^
commit;
-- TEST2 is still empty, so a NOT NULL column can be added
alter table test2 add testfield varchar(20) not null;
commit;
insert into test1 values ('a', 1);
commit;
select * from test2;
