-- 10_local_temporary.sql, master: finding 7. Connect without -ch. Expected: WIN1250 in the SQLDA
create database 'r.fdb' default character set utf8;
create local temporary table ltt (v varchar(10) character set win1250) on commit preserve rows;
commit;
alter table ltt alter v type varchar(12);
commit;
set sqlda_display on;
select v from ltt;
