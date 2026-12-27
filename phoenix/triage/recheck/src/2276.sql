create database '/tmp/triage-2276.fdb' user sysdba;
-- 2276
recreate table his_temp (hid integer, hvalue blob sub_type 1 segment size 80);
recreate table his_temp1 (hid integer, hvalue blob sub_type 1 segment size 80);
set term ^;
create or alter trigger his_temp_au for his_temp active after update position 0 as begin insert into his_temp1 values (old.hid, old.hvalue); end^
set term ;^
commit;
insert into his_temp values (1, 'BLOB_0');
commit;
set term ^;
execute block as begin update his_temp set hvalue = 'BLOB_1' where hid = 1; update his_temp set hvalue = 'BLOB_2' where hid = 1; end^
set term ;^
set list on;
select cast(hvalue as varchar(20)) as h1_2276 from his_temp1;
commit;
