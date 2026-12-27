-- Issue 8950 ALTER TABLE ALTER <indexed non-text col> TYPE VARCHAR leaves the column refusing values the old type can't hold.
-- Our log: Fixed - AlexPeshkoff's 1fcefc66ac and 8b4093cd07 are in our base.
-- Reporter's script (paths dropped).
-- Expected: the four final INSERTs of textual values succeed (no 22018 "Expression evaluation error for index").
create database '/tmp/r8950.fdb' user sysdba;
set list on;
create table t_text_initially(val varchar(50));
create index t_text_init_val on t_text_initially(val);
commit;
create table t_bool_storage(val boolean);
insert into t_bool_storage select iif(mod(i,3)=2, null, mod(i,2) = 0 ) from ( select row_number()over() i from rdb$types );
commit;
create index t_bool_storage_val on t_bool_storage(val);
commit;
create table t_date_storage(val date);
insert into t_date_storage select dateadd(mod(i,5) day to date '01.01.2026') from ( select row_number()over() i from rdb$types );
commit;
create index t_date_storage_val on t_date_storage(val);
commit;
create table t_time_storage(val time);
insert into t_time_storage select dateadd(mod(i,50) second to time '00:00:00') from ( select row_number()over() i from rdb$types );
commit;
create index t_time_storage_val on t_time_storage(val);
commit;
create table t_i128_storage(val int128);
insert into t_i128_storage select 170141183460469231731687303715884105727 - row_number()over() from rdb$types;
commit;
create index t_i128_storage on t_i128_storage(val);
commit;
insert into t_text_initially select * from t_bool_storage;
insert into t_text_initially select * from t_date_storage;
insert into t_text_initially select * from t_time_storage;
insert into t_text_initially select * from t_i128_storage;
commit;
insert into t_text_initially(val) values('textual true');
insert into t_text_initially(val) values('textual 23.03.2026');
insert into t_text_initially(val) values('textual 01:02:03');
insert into t_text_initially(val) values('textual -123456789');
commit;
alter table t_bool_storage alter val type varchar(50);
alter table t_date_storage alter val type varchar(50);
alter table t_time_storage alter val type varchar(50);
alter table t_i128_storage alter val type varchar(50);
commit;
insert into t_bool_storage(val) values('textual true');
insert into t_date_storage(val) values('textual 23.03.2026');
insert into t_time_storage(val) values('textual 01:02:03');
insert into t_i128_storage(val) values('textual -123456789');
commit;
select (select count(*) from t_bool_storage where val starting 'textual') b, (select count(*) from t_date_storage where val starting 'textual') d,
       (select count(*) from t_time_storage where val starting 'textual') t, (select count(*) from t_i128_storage where val starting 'textual') i
from rdb$database;
select count(*) via_index from t_bool_storage x where val = 'textual true' plan (x index (t_bool_storage_val));
