-- issue 3307: a domain CHECK fails with "arithmetic overflow" instead of a validation error, UTF8 connection.
-- Expected (written first): validation error for both inserts on every version (dyemanov: not in 2.5 and 3.0).
set names utf8;
connect '/tmp/red.fdb' user SYSDBA;
create domain dm_id as varchar(255) character set none check (value = 'D') collate none;
create table test (id dm_id not null);
alter table test add constraint pk_test primary key (id);
commit;
insert into test (id) values ('1234567890123456789012345678901');
insert into test (id) values ('12345678901234567890123456789012');
insert into test (id) values ('123456789012345678901234567890123456789012345678901234567890');
