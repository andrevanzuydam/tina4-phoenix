-- #2243: -0e0 and 0e0 through an index
create table a (pz double precision);
insert into a values (0e0);
commit;
set list on;
select count(*) as no_index_eq_minus_zero from a where pz = -0e0;
create index a_pz on a (pz);
commit;
select count(*) as index_eq_minus_zero from a where pz = -0e0;
select count(*) as index_eq_plus_zero from a where pz = 0e0;
select count(*) as index_gt_minus_one from a where pz > -1e0;
-- a unique index must refuse -0e0 next to 0e0
create table u (pz double precision unique);
insert into u values (0e0);
insert into u values (cast(0 as double precision) / cast(-1 as double precision));
commit;
select count(*) as rows_in_unique from u;
