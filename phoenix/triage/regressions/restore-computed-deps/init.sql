create table t_ref (id int, v int);
insert into t_ref values (1, 10);
create sequence g_seq;
set term ^;
create function f_twice(x int) returns int as begin return x * 2; end^
create procedure p_cnt returns (n int) as begin select count(*) from t_ref into n; suspend; end^
set term ;^
create table test (
    id int,
    c_fn computed by (f_twice(id)),
    c_proc computed by ((select n from p_cnt)),
    c_sub computed by ((select max(v) from t_ref)),
    c_seq computed by (gen_id(g_seq, 0))
);
insert into test (id) values (1);
commit;
