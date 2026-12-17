set term ^;
create domain d_date date^
commit^
create domain d_small smallint^
commit^
create domain d_small2 smallint^
commit^
create table host (id int, d date, s smallint)^
commit^
create table host2 (id int, v varchar(1), w varchar(1))^
commit^
create table host3 (id int, w varchar(1), x varchar(1), y varchar(1), d date, s smallint, r varchar(1))^
commit^
-- 1497-date-empty
create table t1 (id int, fromdate date default '')^
commit^
-- 4455-domain-smallint
create domain d1 smallint default 'foo'^
commit^
-- table-time
create table t2 (t time default 'noon')^
commit^
-- table-int-string
create table t3 (i int default 'abc')^
commit^
-- table-boolean
create table t4 (b boolean default 'maybe')^
commit^
-- smallint-overflow
create table t5 (s smallint default 99999)^
commit^
-- negative-overflow
create table t6 (s smallint default -99999)^
commit^
-- varchar-too-long
create table t7 (v varchar(3) default 'abcd')^
commit^
-- char-too-long
create table t8 (c char(2) default 'abc')^
commit^
-- add-column
alter table host add d2 date default 'x'^
commit^
-- alter-column
alter table host alter d set default 'x'^
commit^
-- alter-column-range
alter table host alter s set default 40000^
commit^
-- domain-column
create table t9 (d d_date default 'x')^
commit^
-- alter-domain
alter domain d_date set default 'x'^
commit^
-- alter-domain-small
alter domain d_small set default 99999^
commit^
-- alter-domain-widened
alter domain d_small type int^
commit^
-- alter-domain-new-type
alter domain d_small set default 99999^
commit^
-- alter-domain-same-stmt
alter domain d_small2 set default 99999 type int^
commit^
-- procedure-param
create procedure p1 (a date = 'x') as begin end^
commit^
-- function-param
create function f1 (a int = 'x') returns int as begin return a; end^
commit^
-- package-param
create package pk1 as begin procedure pp (a date = 'x'); end^
commit^
-- date-now
create table c1 (d date default 'NOW')^
commit^
-- date-today
create table c2 (d date default 'TODAY', ts timestamp default 'YESTERDAY')^
commit^
-- date-literal
create table c3 (d date default '2020-01-31', dl date default date '2020-02-01')^
commit^
-- current-date
create table c4 (d date default current_date, t timestamp default current_timestamp)^
commit^
-- null
create table c5 (d date default null)^
commit^
-- smallint-min
create table c6 (s smallint default -32768, m smallint default 32767)^
commit^
-- numeric-rounds
create table c7 (n numeric(5,2) default 1.234)^
commit^
-- int-from-string
create table c8 (i int default '12', b bigint default -9223372036854775808)^
commit^
-- char-fits
create table c9 (v varchar(3) default 'ab', c char(3) default 'abc  ')^
commit^
-- blob
create table c10 (b blob sub_type text default 'any length of text at all')^
commit^
-- user
create table c11 (u varchar(63) default user, r varchar(63) default current_role)^
commit^
-- boolean
create table c12 (b boolean default true, s boolean default 'true')^
commit^
-- decfloat-int128
create table c13 (f decfloat(34) default -1.5e300, i int128 default -170141183460469231731687303715884105727)^
commit^
-- int128-negative
create domain c_i1 as numeric(20,2) default -9999999999999999991^
commit^
-- int128-positive
create table c16 (x int128 default 9999999999999999991, y numeric(20,2) default 9999999999999999991.5)^
commit^
-- int128-domain-min
create domain c_i2 as int128 default -9223372036854775807^
commit^
-- decimal-literal
create table c17 (d decfloat(16) default 1234567890.123456789, n numeric(18,4) default -0.1234)^
commit^
-- int128-too-big
create table t10 (x numeric(20,2) default 9999999999999999999999999999999999999)^
commit^
-- double-too-big-for-float
create table t11 (f float default 1e300)^
commit^
-- double
create table c14 (d double precision default -1.5e300, f float default 2.5)^
commit^
-- domain-ok
create domain c_d date default 'TOMORROW'^
commit^
-- domain-column-ok
create table c15 (d d_date default '2021-03-04')^
commit^
-- alter-column-ok
alter table host alter d set default '2022-05-06'^
commit^
-- alter-domain-ok
alter domain d_date set default 'NOW'^
commit^
-- procedure-param-ok
create procedure c_p (a date = '2020-01-01', b int = -5) as begin end^
commit^
-- function-param-ok
create function c_f (a int = '7') returns int as begin return a; end^
commit^
-- long-fraction
create table c18 (n numeric(9,2) default 0.333333333333333333333, m numeric(9,2) default -0.333333333333333333333)^
commit^
-- long-fraction-int
create table c19 (i int default 1.0000000000000000000001, j int default 1.00000000000000000000000001e0)^
commit^
-- mantissa-exponent
create table c20 (b bigint default 12345678901234567890e-5)^
commit^
-- mantissa-exponent-param
create procedure c_p2 (a bigint = 12345678901234567890e-5) returns (r bigint) as begin r = a; suspend; end^
commit^
-- double-into-varchar
create table c21 (v varchar(5) default 1.5e0)^
commit^
-- default-then-type
alter table host2 alter v set default 'xx', alter v type varchar(2)^
commit^
-- default-alone-too-long
alter table host2 alter w set default 'xx'^
commit^
-- add-then-type
alter table host3 add c varchar(1) default 'xx', alter c type varchar(2)^
commit^
-- default-then-drop-column
alter table host3 alter w set default 'xx', drop w^
commit^
-- default-replaced
alter table host3 alter x set default 'xx', alter x set default 'x'^
commit^
-- default-then-drop-default
alter table host3 alter y set default 'xx', alter y drop default^
commit^
-- default-then-type-date
alter table host3 alter d set default '', alter d type date^
commit^
-- default-then-type-smallint
alter table host3 alter s set default 99999, alter s type smallint^
commit^
-- default-then-rename
alter table host3 alter r set default 'xx', alter r to r2^
commit^
-- array-create
create table c22 (a int[3] default 'x', b varchar(1)[3] default 'xx')^
commit^
-- array-add
alter table c22 add arr int[3] default 'x'^
commit^
-- int128-overflow
create table t12 (x int128 default 170141183460469231731687303715884105728)^
commit^
-- hex-bigint-overflow
create table t13 (x bigint default 0xFFFFFFFFFFFFFFFF)^
commit^
-- double-too-long
create table t14 (x varchar(18) default 1.00000000000000000000e0)^
commit^
-- use-defaults
insert into c3 default values returning d^
commit^
-- use-numeric
insert into c7 default values returning n^
commit^
-- use-int
insert into c8 default values returning i^
commit^
-- use-char
insert into c9 default values returning c^
commit^
-- use-smallint
insert into c6 default values returning s^
commit^
-- use-domain
insert into c15 default values returning d^
commit^
-- use-procedure
execute procedure c_p^
commit^
-- use-function
select c_f() from rdb$database^
commit^
-- use-int128
insert into c16 default values returning y^
commit^
-- use-long-fraction
insert into c18 default values returning n^
commit^
-- use-long-fraction-neg
insert into c18 default values returning m^
commit^
-- use-long-fraction-int
insert into c19 default values returning i^
commit^
-- use-mantissa-exponent
insert into c20 default values returning b^
commit^
-- use-mantissa-param
select r from c_p2^
commit^
-- use-default-then-type
insert into host2 (id) values (1) returning v^
commit^
-- use-add-then-type
insert into host3 (id) values (1) returning c^
commit^
-- use-default-replaced
insert into host3 (id) values (2) returning x^
commit^
set term ;^
