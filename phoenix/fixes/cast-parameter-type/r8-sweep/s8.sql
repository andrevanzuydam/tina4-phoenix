set planonly;
set sqlda_display on;
select ? + 1 from rdb$database;
select cast(? + 1 as varchar(10)) from rdb$database;
select 1 from rdb$database where 5 = ? + 1;
select cast(-? as integer) from rdb$database;
select cast(iif(1 = 1, ?, ?) - 1 as integer) from rdb$database;
