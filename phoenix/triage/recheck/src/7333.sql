-- Issue 7333 Too long value into a UNICODE_FSS column silently truncated with connection charset UNICODE_FSS.
-- Our log: Fixed - with `-ch unicode_fss` the 15-byte, 16-byte and 6-byte values into CHAR(5) are all refused with
-- "string right truncation". (SET NAMES + CONNECT stands in for -ch; same connection charset.)
-- Expected: '12345' stored; '123456789012345' (15 bytes = 5*3, the exact byte length), '1234567890123456' and '123456'
-- all refused with string right truncation, under NONE and under UNICODE_FSS; only row 1 is stored.
create database '/tmp/r7333.fdb' user sysdba;
create table with_unicode_fss (id integer, val char(5) character set unicode_fss);
commit;
set names none;
connect '/tmp/r7333.fdb';
select 'NONE' cs, rdb$character_set_name from mon$attachments a join rdb$character_sets c on c.rdb$character_set_id = a.mon$character_set_id where a.mon$attachment_id = current_connection;
insert into with_unicode_fss (id, val) values (1, '12345');
insert into with_unicode_fss (id, val) values (2, '123456789012345');
commit;
set names unicode_fss;
connect '/tmp/r7333.fdb';
select 'UNICODE_FSS' cs, rdb$character_set_name from mon$attachments a join rdb$character_sets c on c.rdb$character_set_id = a.mon$character_set_id where a.mon$attachment_id = current_connection;
insert into with_unicode_fss (id, val) values (2, '123456789012345');
insert into with_unicode_fss (id, val) values (3, '1234567890123456');
insert into with_unicode_fss (id, val) values (4, '123456');
insert into with_unicode_fss (id, val) values (5, '12345678901234');
update with_unicode_fss set val = '123456789012345' where id = 1;
commit;
select id, cast(val as varchar(50)) v from with_unicode_fss;
