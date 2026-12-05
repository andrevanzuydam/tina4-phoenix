create database '/tmp/triage-2084.fdb' user sysdba;
select *
from rdb$relations r left join
(select first 1 * from rdb$relation_fields rf
 where err_identifier =  rf.rdb$relation_name
 order by rdb$field_name) r1
on r.rdb$relation_name = r1.rdb$relation_name;
select * from (select err_identifier from rdb$database) d;
select * from rdb$database d where exists (select 1 from rdb$database where err_two = 1);
