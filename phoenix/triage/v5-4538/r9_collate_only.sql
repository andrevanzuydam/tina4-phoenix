-- 9_collate_only.sql, master: finding 5. Expected: UTF8 / UNICODE_CI, WIN1250 / WIN_CZ
create database 'r.fdb' default character set utf8;
create table t (a varchar(10), b varchar(10) character set win1250);
commit;
alter table t alter a type varchar(12) collate unicode_ci;
alter table t alter b type varchar(12) collate win_cz;
commit;
show table t;
