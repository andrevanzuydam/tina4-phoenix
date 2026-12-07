-- #9280 check for Windows: run with  isql -q -i gh9280.sql
-- Every count must be 30000. Edit the path in both lines below if C:\fbtest isn't where you want the database.
create database 'C:\fbtest\gh9280.fdb' user sysdba password 'masterkey' page_size 4096;
set bail on;
set list on;
create exception exc_parallel_workers_required q'[Config parameter ParallelWorkers = @1 must be set to 2 or greater.]';
create exception exc_not_enough_data_for_test q'[At least 2 PP must be allocated for data of 'T' table. Currently only @1 PP are used.]';
create table t (id int, z timestamp with time zone, d decfloat(16), pad varchar(1000) character set octets);
commit;

set term ^;
execute block as
    declare n int;
begin
    select rdb$config_value from rdb$config where rdb$config_name = 'ParallelWorkers' into n;
    if (n < 2) then
        exception exc_parallel_workers_required using (n);

    n = 0;
    while (n < 30000) do
    begin
        insert into t values (:n, timestamp '2024-01-01 00:00:00 +00:00', 2.5,
            cast(rpad(hex_encode(gen_uuid()), 1000, hex_encode(gen_uuid())) as varchar(1000) character set octets));
        n = n + 1;
    end

    select count(*) from rdb$pages p join rdb$relations r on r.rdb$relation_id = p.rdb$relation_id
    where r.rdb$relation_name = 'T' and p.rdb$page_type = 4
    into n;
    if (n < 2) then
        exception exc_not_enough_data_for_test using (n);
end
^
set term ;^
commit;

set time zone '+12:00';
set decfloat round down;
create index iz on t computed by (cast(z as timestamp));
create index idf on t computed by (cast(d as integer));
create index ip on t (id) where cast(d as integer) = 2;
commit;

select count(*) as tz_natural from t where cast(z as timestamp) = timestamp '2024-01-01 12:00:00' plan (t natural);
select count(*) as tz_indexed from t where cast(z as timestamp) = timestamp '2024-01-01 12:00:00' plan (t index (iz));
select count(*) as round_natural from t where cast(d as integer) = 2 plan (t natural);
select count(*) as round_indexed from t where cast(d as integer) = 2 plan (t index (idf));
select count(*) as partial_natural from t where cast(d as integer) = 2 and id >= 0 plan (t natural);
select count(*) as partial_indexed from t where cast(d as integer) = 2 and id >= 0 plan (t index (ip));
commit;

connect 'C:\fbtest\gh9280.fdb' user sysdba password 'masterkey';
create index iz2 on t computed by (cast(z as timestamp) + 0);
commit;
select count(*) as default_natural from t
where cast(z as timestamp) + 0 = cast(timestamp '2024-01-01 00:00:00 +00:00' as timestamp) plan (t natural);
select count(*) as default_indexed from t
where cast(z as timestamp) + 0 = cast(timestamp '2024-01-01 00:00:00 +00:00' as timestamp) plan (t index (iz2));