-- #558: Czech 'ch' is one letter and sorts between 'h' and 'i'
create table t (name varchar(10) character set iso8859_2 collate cs_cz);
insert into t values ('cc');
insert into t values ('ch');
insert into t values ('cz');
insert into t values ('hh');
insert into t values ('ii');
insert into t values ('kk');
commit;
set list off;
select name as "CS_CZ (ISO8859_2)" from t order by name;
-- the same words with an ICU Czech collation
create collation cs_icu for utf8 from unicode 'LOCALE=cs_CZ';
commit;
create table u (name varchar(10) character set utf8 collate cs_icu);
insert into u select name from t;
commit;
select name as "ICU cs_CZ (UTF8)" from u order by name;
