create database '/tmp/triage-2984.fdb' user sysdba;
create table t (a int primary key);
alter table mon$statements add constraint z foreign key (mon$statement_id) references t (a);
