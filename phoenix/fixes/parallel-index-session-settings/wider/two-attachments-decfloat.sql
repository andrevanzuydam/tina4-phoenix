-- the same with DECFLOAT rounding: attachment 1 rounds half up (default), attachment 2 rounds down
create table d (id integer, v decfloat(16));
create index d_int on d computed by (cast(v as integer));
commit;
insert into d values (1, 2.5);
commit;

connect '/tmp/red.fdb' user SYSDBA;
set decfloat round floor;
insert into d values (2, 2.5);
commit;

connect '/tmp/red.fdb' user SYSDBA;
set plan on;
select count(*) as through_index from d where cast(v as integer) = 3;
select count(*) as natural_scan from d where cast(v as integer) = 3 plan (d natural);
set plan off;
