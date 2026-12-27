-- Issue 5650: fetching a UTF8 blob that can't be transliterated to WIN1252 gives no row and no error.
-- Our log: Fixed - a WIN1252 connection gets "Cannot transliterate character between character sets" for the blob row.
-- Expected now: under UTF8 one row; under WIN1252 the select gives "Cannot transliterate character between character sets".
set names utf8;
create database '/tmp/t5650.fdb' user SYSDBA;
create table test_clob (id integer, utf8_blob blob sub_type text character set utf8);
commit;
insert into test_clob(id, utf8_blob) values (1, x'e19aa0');
commit;
set blob all;
select * from test_clob;
commit;
set names win1252;
connect '/tmp/t5650.fdb' user SYSDBA;
select * from test_clob;
select 'after select' as marker from rdb$database;
