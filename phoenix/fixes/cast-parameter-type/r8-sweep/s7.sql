set planonly;
set sqlda_display on;
select cast(? as char(3)) from rdb$database;
select cast(iif(1 = 1, ?, ?) as char(3)) from rdb$database;
select cast(? as numeric(18,4)) from rdb$database;
select cast(iif(1 = 1, ?, ?) as numeric(18,4)) from rdb$database;
select cast(? as varchar(10) character set utf8 collate unicode_ci_ai) from rdb$database;
select cast(iif(1 = 1, ?, ?) as varchar(10) character set utf8 collate unicode_ci_ai) from rdb$database;
