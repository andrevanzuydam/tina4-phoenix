-- 11_package_constant.sql, master: question 4. Expected: no crash before or after the patch
create database 'r.fdb';
set term ^;
create package p as begin constant c varchar(5) = 'a'; constant n nchar(5) = 'a'; end^
commit^
alter package p as begin constant c varchar(10) = 'bb'; constant n nchar(10) = 'bb'; end^
commit^
create or alter package p as begin constant c varchar(12) collate none = 'cc'; constant n nchar(12) = 'cc'; end^
commit^
set term ;^
select p.c, p.n from rdb$database;
