set list on;
create table t (id int generated always as identity, v int);
create view v_chk as select id, v from t where v > 0 with check option;
create view v_plain as select id, v from t where v > 0;
commit;
insert into v_plain (v) values (1);
insert into v_chk (v) values (2);
insert into v_chk (id, v) overriding system value values (10, 3);
select id, v from t order by v;
