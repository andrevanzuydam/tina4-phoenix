create database '/tmp/triage-2227.fdb' user sysdba;
create table tab (id integer, a varchar(100), constraint cu unique (a));
commit;
recreate table tab (id integer, a varchar(9000), constraint cu unique (a));
recreate table tab (id integer, a varchar(9000), constraint cu unique (a));
drop table tab;
commit;
show table tab;
