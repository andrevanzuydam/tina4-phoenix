-- BIGINT / NUMERIC(18,0) index keys near the end of the INT64 range, searched with values
-- at scale 1 (a separate finding from the rounding fix - see int64-key-edge.md).
create table bx (id integer, v bigint); create index bx_v on bx (v);
create table nx (id integer, v numeric(18,0)); create index nx_v on nx (v);
commit;
insert into bx values (1, -922337203685477581); insert into bx values (2, 5); insert into bx values (3, -9223372036854775808);
insert into bx values (4, 922337203685477581); insert into bx values (5, 9223372036854775807); insert into bx values (6, 922337203685477580);
insert into nx select * from bx;
commit;
set list on;
set echo on;
select count(*), sum(id) from bx where v < -922337203685477580.8 plan (bx index (bx_v));
select count(*), sum(id) from bx where v < -922337203685477580.8 plan (bx natural);
select count(*), sum(id) from bx where v <= -922337203685477581.0 plan (bx index (bx_v));
select count(*), sum(id) from bx where v <= -922337203685477581.0 plan (bx natural);
select count(*), sum(id) from bx where v = -922337203685477581.0 plan (bx index (bx_v));
select count(*), sum(id) from bx where v = -922337203685477581.0 plan (bx natural);
select count(*), sum(id) from bx where v = 922337203685477581.0 plan (bx index (bx_v));
select count(*), sum(id) from bx where v = 922337203685477581.0 plan (bx natural);
select count(*), sum(id) from bx where v >= 922337203685477580.5 plan (bx index (bx_v));
select count(*), sum(id) from bx where v >= 922337203685477580.5 plan (bx natural);
select count(*), sum(id) from bx where v > 922337203685477580.7 plan (bx index (bx_v));
select count(*), sum(id) from bx where v > 922337203685477580.7 plan (bx natural);
select count(*), sum(id) from bx where v between 922337203685477580.0 and 922337203685477581.0 plan (bx index (bx_v));
select count(*), sum(id) from bx where v between 922337203685477580.0 and 922337203685477581.0 plan (bx natural);
select count(*), sum(id) from nx where v = 922337203685477581.0 plan (nx index (nx_v));
select count(*), sum(id) from nx where v = 922337203685477581.0 plan (nx natural);
-- controls: the same rows searched with scale 0 values, and a scale 1 value small enough
-- to fit an INT64 at scale 1
select count(*), sum(id) from bx where v = -922337203685477581 plan (bx index (bx_v));
select count(*), sum(id) from bx where v <= -922337203685477581 plan (bx index (bx_v));
select count(*), sum(id) from bx where v = 922337203685477581 plan (bx index (bx_v));
select count(*), sum(id) from bx where v = 5.0 plan (bx index (bx_v));
-- the same value written with one or two decimal places: 92233720368547758.0 fits an INT64 at
-- scale 1, 92233720368547758.00 doesn't fit at scale 2
insert into bx values (7, 92233720368547758);
select count(*), sum(id) from bx where v = 92233720368547758.0 plan (bx index (bx_v));
select count(*), sum(id) from bx where v = 92233720368547758.00 plan (bx index (bx_v));
select count(*), sum(id) from bx where v = 92233720368547758.00 plan (bx natural);
rollback;
-- small values hit it too: 1.0000000000000000000001 is an INT128 at scale 22, which overflows an
-- INT64 at that scale and is keyed as MAX_SINT64 at scale 22 = 0.00092..., so <= stops short of 1
create table sx (id integer, v bigint); create index sx_v on sx (v);
commit;
insert into sx values (1, 0); insert into sx values (2, 1); insert into sx values (3, 2);
commit;
select count(*), sum(id) from sx where v <= 1.0000000000000000000001 plan (sx index (sx_v));
select count(*), sum(id) from sx where v <= 1.0000000000000000000001 plan (sx natural);
select count(*), sum(id) from sx where v = 1.0000000000000000000000 plan (sx index (sx_v));
select count(*), sum(id) from sx where v = 1.0000000000000000000000 plan (sx natural);
