create database '/tmp/triage-3240.fdb' user sysdba;
-- 3240
create table temp_table (id integer not null, value1 integer,
  value_calc1 computed by (case value1 when 1 then 1 when 2 then 2 when 3 then 3 when 4 then 4 when 5 then 5 when 6 then 6 when 7 then 7 when 8 then 8 when 9 then 9 when 10 then 10 else 11 end),
  value_calc2 computed by (case value_calc1 when 1 then 1 when 2 then 2 when 3 then 3 when 4 then 4 when 5 then 5 when 6 then 6 when 7 then 7 when 8 then 8 when 9 then 9 when 10 then 10 else 11 end),
  value_calc3 computed by (case value_calc2 when 1 then 1 when 2 then 2 when 3 then 3 when 4 then 4 when 5 then 5 when 6 then 6 when 7 then 7 when 8 then 8 when 9 then 9 when 10 then 10 else 11 end),
  value_calc4 computed by (case value_calc3 when 1 then 1 when 2 then 2 when 3 then 3 when 4 then 4 when 5 then 5 when 6 then 6 when 7 then 7 when 8 then 8 when 9 then 9 when 10 then 10 else 11 end),
  value_calc5 computed by (case value_calc4 when 1 then 1 when 2 then 2 when 3 then 3 when 4 then 4 when 5 then 5 when 6 then 6 when 7 then 7 when 8 then 8 when 9 then 9 when 10 then 10 else 11 end),
  value_calc6 computed by (case value_calc5 when 1 then 1 when 2 then 2 when 3 then 3 when 4 then 4 when 5 then 5 when 6 then 6 when 7 then 7 when 8 then 8 when 9 then 9 when 10 then 10 else 11 end),
  value_calc7 computed by (case value_calc6 when 1 then 1 when 2 then 2 when 3 then 3 when 4 then 4 when 5 then 5 when 6 then 6 when 7 then 7 when 8 then 8 when 9 then 9 when 10 then 10 else 11 end),
  value_calc8 computed by (case value_calc7 when 1 then 1 when 2 then 2 when 3 then 3 when 4 then 4 when 5 then 5 when 6 then 6 when 7 then 7 when 8 then 8 when 9 then 9 when 10 then 10 else 11 end),
  constraint pk_tt primary key (id));
insert into temp_table (id, value1) values (1, 3);
set list on;
select value_calc8 as v_3240 from temp_table;
