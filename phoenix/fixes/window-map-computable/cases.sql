-- Issue 9505: a derived table with a window or an aggregate, joined on a key.
-- 1. window with PARTITION BY: HASH join (5.0.4), master today JOIN (the bug), fix HASH.
-- 2. window without PARTITION BY: HASH everywhere (control).
-- 3. GROUP BY with SUM: HASH on 5.0.4; master today theory JOIN; fix HASH.
-- 4. LATERAL, window over the outer row (the 8628 / 28bc822df9 shape): a right count, no error.
-- 5. LATERAL, aggregate over the outer row: a right count, no error.
create table t (id integer, k integer);
commit;
set term ^;
execute block as declare i integer = 1; begin while (i <= 1000) do begin insert into t values (:i, mod(:i, 10)); i = i + 1; end end^
set term ;^
commit;
set plan on;
select count(*) as c1 from (select id, row_number() over (partition by k order by id) r from t) a
 join (select id, row_number() over (partition by k order by id) r from t) b on b.id = a.id;
select count(*) as c2 from (select id, row_number() over (order by id) r from t) a
 join (select id, row_number() over (order by id) r from t) b on b.id = a.id;
select count(*) as c3 from (select k, sum(id) s from t group by k) a
 join (select k, sum(id) s from t group by k) b on b.k = a.k;
set plan off;
select count(*) as c4, sum(x.r) as s4 from t o
 cross join lateral (select max(i.id) over (partition by i.k) + o.id as r from t i where i.id = o.id) x;
select count(*) as c5, sum(x.s) as s5 from t o
 cross join lateral (select sum(i.id + o.k) as s from t i where i.k = o.k) x;
-- 6. LATERAL, outer reference only inside PARTITION BY: must still be evaluated after o.
select count(*) as c6, sum(x.r) as s6 from t o
 cross join lateral (select count(*) over (partition by i.k + o.k) + o.id as r from t i where i.k = o.k) x;
