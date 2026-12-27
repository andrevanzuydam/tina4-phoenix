-- issue 3429: LIKE on a UNICODE_FSS column through a UNICODE_FSS connection.
-- Expected (written first): both rows for LIKE and STARTING WITH, no transliteration error, on every version.
set names unicode_fss;
connect '/tmp/red.fdb' user SYSDBA;
create table testtable (id integer not null, testunicode varchar(50) character set unicode_fss);
insert into testtable values (1, 'test1');
insert into testtable values (2, 'test2 à');
commit;
alter table testtable add constraint pk_testtable primary key (id);
commit;
select id as like_id from testtable where testunicode like 'te%';
select id as starting_id from testtable where testunicode starting with 'te';
