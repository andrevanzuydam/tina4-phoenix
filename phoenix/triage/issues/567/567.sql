-- #567: a domain's CHECK bounds don't fit its NUMERIC(16,5) - the first insert of 1.00 failed on 1.5
create domain invalid_domain as numeric(16,5) default 0
  check (value between -99999999999999.99 and +99999999999999.99);
commit;
create table test_table (test_col invalid_domain);
commit;
insert into test_table values (1.00);
select * from test_table;
