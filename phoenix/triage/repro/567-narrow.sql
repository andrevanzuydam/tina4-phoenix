set list on;
-- the CHECK alone, as a comparison
select 'between' as t from rdb$database where cast(1 as numeric(16,5)) between -99999999999999.99 and 99999999999999.99;
-- one side at a time
select 'lt' as t from rdb$database where cast(1 as numeric(16,5)) < 99999999999999.99;
-- the constant flipped to the left
select 'lt-flipped' as t from rdb$database where 99999999999999.99 > cast(1 as numeric(16,5));
-- a constant that fits after rescaling to 5 places (9.22e18 / 1e5 = 92233720368547)
select 'fits' as t from rdb$database where cast(1 as numeric(16,5)) < 92233720368547.75;
select 'just over' as t from rdb$database where cast(1 as numeric(16,5)) < 92233720368548.00;
-- two columns of different scale, no literal
select 'scales' as t from rdb$database where cast(1 as numeric(18,5)) < cast(99999999999999.99 as numeric(18,2));
-- the same with the smaller scale on the left
select 'scales-flipped' as t from rdb$database where cast(99999999999999.99 as numeric(18,2)) > cast(1 as numeric(18,5));
-- arithmetic for comparison: what does subtraction do
select cast(99999999999999.99 as numeric(18,2)) - cast(1 as numeric(18,5)) as diff from rdb$database;
