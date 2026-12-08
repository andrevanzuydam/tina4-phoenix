set decfloat round floor;
select trunc(cast(2.5 as decfloat(16))) as trunc_floor, cast(trunc(cast(2.5 as decfloat(16))) as integer) as cast_trunc_floor from rdb$database;
set decfloat round ceiling;
select trunc(cast(2.5 as decfloat(16))) as trunc_ceiling, cast(trunc(cast(2.5 as decfloat(16))) as integer) as cast_trunc_ceiling from rdb$database;
