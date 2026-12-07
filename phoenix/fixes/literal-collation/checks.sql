-- Controls: things the fix must not change, and literals of another character set.
set list on;
create table tab (ci_ai_field varchar(5) character set utf8 collate unicode_ci_ai, u_field varchar(5) character set utf8 collate unicode,
  n integer, d date, b blob sub_type text character set utf8 collate unicode);
insert into tab values ('c','c', 1, date '2020-01-01', 'c');
insert into tab values ('C','C', 2, date '2020-01-02', 'C');
commit;
select count(*) ci_ai_eq             from tab where ci_ai_field = 'c';
select count(*) ci_ai_rev            from tab where 'c' = ci_ai_field;
select count(*) u_eq                 from tab where u_field = 'c';
select count(*) u_eq_win1252         from tab where u_field = _win1252 'c';
select count(*) u_eq_none            from tab where u_field = _none 'c';
select count(*) num_eq               from tab where n = '1';
select count(*) num_between          from tab where n between '1' and '1';
select count(*) num_in               from tab where n in ('1', '7');
select count(*) date_eq              from tab where d = '2020-01-01';
select count(*) num_like             from tab where n like '1%';
select count(*) rev_num_like         from tab where '1' like n;
select count(*) blob_eq              from tab where b = 'c';
select count(*) lit_lit              from rdb$database where 'c' = 'C';
select count(*) col_col              from tab where u_field = ci_ai_field;
select iif(u_field = 'c', 'Y', 'N') iif_val from tab order by n;
select count(*) eb_param from rdb$database where 1 = (select count(*) from tab where u_field = 'c');
set term ^;
execute block returns (eb_count integer) as
  declare p varchar(5) = 'c';
begin
  select count(*) from tab where u_field = :p into eb_count;
  suspend;
end^
set term ;^
create index tab_ci on tab(ci_ai_field);
commit;
set plan on;
select count(*) idx_ci_ai_eq         from tab where ci_ai_field = 'c';
set plan off;
set sqlda_display on;
set planonly on;
select 'c' = u_field from tab where u_field = ? and ? in ('a', u_field) and ? like 'c%';
set planonly off;
set sqlda_display off;
