-- Issue 5748: a CAST around CASE (or IIF) should hand its type to the parameters inside.
-- isql can't bind "?" itself: types come from sqlda_display + planonly (prepare only),
-- values go through EXECUTE STATEMENT, where the engine passes them in the described types.
create table test_inference (id integer, value1 varchar(50));
insert into test_inference values (1, 'a');
commit;

set planonly;
set sqlda_display on;
-- works on master: the parameters take the column's type
select id from test_inference where value1 = case when 1 = 1 then ? else ? end;
-- the reporter's statement: both parameters should be VARCHAR(255)
select id from test_inference where value1 = cast(case when 1 = 1 then ? else ? end as varchar(255));
select cast(iif(id = 1, ?, ?) as integer) from test_inference;
select cast(case id when 1 then ? else ? end as numeric(10,2)) from test_inference;
set sqlda_display off;
set planonly;

set list on;
set term ^;
execute block returns (r integer) as
begin
    execute statement ('select id from test_inference where value1 = cast(case when 1 = 1 then ? else ? end as varchar(255))') ('a', 'b') into r;
    suspend;
end^
execute block returns (r integer) as
begin
    execute statement ('select cast(iif(id = 1, ?, ?) as integer) from test_inference') ('41', 2) into r;
    suspend;
end^
set term ;^
