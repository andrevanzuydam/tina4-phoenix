create table t (abc int not null, foo int,
    constraint c_foo check (foo > 0),
    constraint c_abc check (abc > 0));
commit;
alter table t drop foo;
commit;
select rdb$constraint_name from rdb$relation_constraints
 where rdb$relation_name = 'T' and rdb$constraint_type = 'CHECK';
insert into t (abc) values (-1);
select count(*) rows_with_negative_abc from t where abc < 0;
