-- issue 2479 (CORE-2043): column defaults through a view.
-- Expected (as the reporter asks): NEW.FIELD2 = 2 in both triggers. Prediction: table 2, view <null>
-- (views have no defaults of their own); a design question, not a crash.
create exception error 'x';
create table test_table (field1 integer default 1, field2 integer default 2);
create view test_view as select * from test_table;
create table log (src varchar(10), v varchar(10));
set term ^;
create trigger t_bi for test_table before insert as begin insert into log values ('table', coalesce(new.field2, '<null>')); end^
create trigger v_bi for test_view before insert as begin insert into log values ('view', coalesce(new.field2, '<null>')); end^
set term ;^
commit;
insert into test_table (field1) values (3);
insert into test_view (field1) values (3);
select * from log;
select field1, field2 from test_table;
