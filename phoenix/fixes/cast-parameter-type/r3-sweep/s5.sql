create table t (id integer);
insert into t values (1);
commit;
set planonly;
set sqlda_display on;
select cast(upper(?) as date) from t;
select cast(iif(1 = 1, ?, ?) as char(3)) from t;
set sqlda_display off;
set planonly;
set list on;
set term ^;
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(lower(?) as integer) from t') ('12') into r; suspend;
end^
execute block returns (r varchar(40)) as
begin
    execute statement ('select cast(upper(?) as date) from t') ('today') into r; suspend;
end^
set term ;^
