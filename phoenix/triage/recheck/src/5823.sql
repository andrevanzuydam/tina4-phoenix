-- Issue 5823 (CORE5556) Index on a column added with a domain default (NOT NULL) finds nothing for old rows.
-- Our log: Fixed - through the index the 3 rows with the default are found, as by a scan. (Reporter's "better
-- example" has 5 rows; used as written.)
-- Expected: indexed and natural counts both 5 for SKUPINA = 'ALL'.
create database '/tmp/r5823.fdb' user sysdba;
set term ^;
create table TRASH (PKID int)^
commit^
insert into TRASH(PKID) values (1)^
insert into TRASH(PKID) values (2)^
insert into TRASH(PKID) values (3)^
insert into TRASH(PKID) values (4)^
insert into TRASH(PKID) values (5)^
commit^
create domain CCSKUPINA varchar(50) default 'ALL' not null^
alter table TRASH add SKUPINA CCSKUPINA^
create index TRASH_PARAM on TRASH (SKUPINA, PKID)^
commit^
set term ;^
set list on;
select * from TRASH A where A.SKUPINA='ALL';
select count(*) via_index from TRASH A where A.SKUPINA='ALL' plan (A index (TRASH_PARAM));
select count(*) via_scan from TRASH A where A.SKUPINA='ALL' plan (A natural);
