set list on;
create table t1 (id int generated always as identity, v int);
create table t2 (k int);
create view v_join as select t1.id, t2.k from t1 join t2 on t2.k = t1.v;
set term ^;
create trigger tr_v_join for v_join before insert as begin rdb$set_context('USER_SESSION','NEWID', new.id); end^
set term ;^
commit;
insert into v_join (id, k) values (10, 1);
select rdb$get_context('USER_SESSION','NEWID') as id_k from rdb$database;
insert into v_join (k, id) values (2, 20);
select rdb$get_context('USER_SESSION','NEWID') as k_id from rdb$database;
