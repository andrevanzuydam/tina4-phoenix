-- #1057 udf's adaptive return type
-- The report is about descriptor-based UDFs such as fbudf's i64nvl returning
-- garbage for the wrong argument type. Check what 6.0 does with UDFs at all.
set list on;

-- 1. Declare the UDF from the report (fbudf, by descriptor).
declare external function i64nvl
  bigint by descriptor, bigint by descriptor
  returns parameter 2
  entry_point 'idNvl' module_name 'fbudf';
commit;

-- 2. Call it the way the report did.
select i64nvl(1, 1) from rdb$database;

-- 3. The built-in that replaces *nvl, with the same arguments.
select coalesce(1, 1) as coalesce_int, coalesce(cast(null as bigint), 1) as coalesce_bigint
  from rdb$database;
