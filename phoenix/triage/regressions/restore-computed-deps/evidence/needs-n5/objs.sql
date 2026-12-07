create table t_ref (id int, v int);
insert into t_ref values (1, 10);
insert into t_ref values (2, 20);
create domain d_pos int check (value > 0);
create domain d_cmp int;
create sequence g_seq;
create exception e_bad 'bad';
set term ^;
create function f_twice(x int) returns int as begin return x * 2; end^
create function f_tr(x int) returns int as begin return x + 1; end^
create function f_vw(x int) returns int as begin return x + 2; end^
create function f_ck(x int) returns int as begin return x; end^
create function f_def(x int) returns int as begin return x; end^
create function f_pr(x int) returns int as begin return x * 3; end^
create procedure p_cnt returns (n int) as begin select count(*) from t_ref into n; suspend; end^
set term ;^
create table t_mix (
  id int not null primary key,
  s varchar(20),
  c_fn computed by (f_twice(id)),
  c_proc computed by ((select n from p_cnt)),
  c_sub computed by ((select count(*) from t_ref r where r.id <= t_mix.id)),
  c_chain computed by (c_fn + 1),
  c_seq computed by (gen_id(g_seq, 0)),
  c_cast computed by (cast(id as d_cmp))
);
create table t_dom (id d_pos, c computed by (id * 10));
create table t_ck (id int, constraint ck_f check (f_ck(id) >= 0), constraint ck_t check (id <= (select max(v) from t_ref)));
set term ^;
create trigger tr_ref for t_ref before insert as begin new.v = f_tr(new.v) + gen_id(g_seq, 0); if (new.v < 0) then exception e_bad; end^
create procedure p_use returns (n int) as begin n = f_pr(1); select count(*) from t_ref into :n; suspend; end^
set term ;^
create view v_ref (id, x) as select id, f_vw(v) from t_ref;
insert into t_mix (id, s) values (1, 'ab');
commit;
