create table t (id integer, k integer);
commit;
set term ^;
execute block as declare i integer = 1; begin while (i <= 1000) do begin insert into t values (:i, mod(:i, 10)); i = i + 1; end end^
set term ;^
commit;
set plan on;
set stats on;
select count(*) from (select id, row_number() over (partition by k order by id) r from t) a
 join (select id, row_number() over (partition by k order by id) r from t) b on b.id = a.id;
select count(*) from (select id, row_number() over (order by id) r from t) a
 join (select id, row_number() over (order by id) r from t) b on b.id = a.id;
