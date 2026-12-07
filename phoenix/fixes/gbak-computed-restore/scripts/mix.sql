create table t_ref (id int);
insert into t_ref values (1);
insert into t_ref values (2);
set term ^;
create function f_twice(x int) returns int as begin return x * 2; end^
create procedure p_cnt returns (n int) as begin select count(*) from t_ref into n; suspend; end^
set term ;^
create table t_mix (
  id int not null primary key,
  s varchar(20),
  c_up computed by (upper(s)),
  c_fn computed by (f_twice(id)),
  c_proc computed by ((select n from p_cnt)),
  c_sub computed by ((select count(*) from t_ref r where r.id <= t_mix.id)),
  c_chain computed by (c_fn + 1),
  c_null computed by (null)
);
create index ix_mix_c on t_mix computed by (c_up);
create view v_mix (id, c_up, expr) as select id, c_up, id + c_fn from t_mix;
create domain d_pos int check (value > 0);
create table t_dom (id d_pos, c computed by (id * 10));
insert into t_mix (id, s) values (1, 'ab');
insert into t_mix (id, s) values (2, 'cd');
insert into t_dom values (5);
commit;
