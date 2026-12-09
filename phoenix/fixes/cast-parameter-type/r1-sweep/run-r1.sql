create domain dnn integer not null;
create domain dv varchar(7);
create sequence g;
create table t (id integer, bi bigint, n numeric(10,2), d double precision, v varchar(20),
  dt date, ts timestamp with time zone, b blob sub_type text, bo boolean, u varchar(10) character set utf8);
insert into t values (1, 10, 2.50, 1.5, 'abc', date '2026-12-09', timestamp '2026-12-09 10:00:00 UTC', 'blob', true, 'x');
commit;
set list on;
set term ^;
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as integer) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as integer) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as varchar(10)) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as varchar(10)) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as numeric(10,2)) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as numeric(10,2)) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as date) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as date) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as dnn) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as dnn) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as dv) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as dv) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as type of column t.n) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as type of column t.n) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(id + ? as varchar(10)) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(id + ? as varchar(10)) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(v || ? as varchar(30)) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(v || ? as varchar(30)) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? || v as varchar(30)) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? || v as varchar(30)) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when id = ? then ''a'' else ''b'' end as varchar(5)) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when id = ? then ''a'' else ''b'' end as varchar(5)) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then ? else v end as varchar(30)) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then ? else v end as varchar(30)) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then v else ? end as integer) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then v else ? end as integer) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then ? else 1 end as varchar(5)) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then ? else 1 end as varchar(5)) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(iif(id = 1, ?, n) as integer) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(iif(id = 1, ?, n) as integer) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(iif(? = 1, id, 2) as varchar(5)) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(iif(? = 1, id, 2) as varchar(5)) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(coalesce(?, id) as varchar(10)) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(coalesce(?, id) as varchar(10)) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(coalesce(v, ?) as varchar(30)) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(coalesce(v, ?) as varchar(30)) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(nullif(id, ?) as varchar(10)) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(nullif(id, ?) as varchar(10)) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(decode(?, 1, ''x'', ''y'') as varchar(5)) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(decode(?, 1, ''x'', ''y'') as varchar(5)) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(decode(id, ?, ''x'', ''y'') as varchar(5)) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(decode(id, ?, ''x'', ''y'') as varchar(5)) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(decode(id, 1, ?, v) as varchar(30)) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(decode(id, 1, ?, v) as varchar(30)) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(substring(v from ? for ?) as varchar(10)) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(substring(v from ? for ?) as varchar(10)) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(trim(? from v) as varchar(10)) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(trim(? from v) as varchar(10)) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(upper(v) || ? as varchar(30)) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(upper(v) || ? as varchar(30)) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(dateadd(? day to dt) as varchar(30)) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(dateadd(? day to dt) as varchar(30)) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(dt + ? as date) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(dt + ? as date) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(n * ? as integer) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(n * ? as integer) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(abs(?) as integer) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(abs(?) as integer) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(char_length(?) as varchar(10)) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(char_length(?) as varchar(10)) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(cast(? as integer) as varchar(10)) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(cast(? as integer) as varchar(10)) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then cast(? as integer) else ? end as varchar(10)) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then cast(? as integer) else ? end as varchar(10)) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast((select first 1 id from t where id = ?) as varchar(10)) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast((select first 1 id from t where id = ?) as varchar(10)) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as varchar(10) character set utf8) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as varchar(10) character set utf8) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as blob sub_type text) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as blob sub_type text) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as boolean) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as boolean) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as timestamp with time zone) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as timestamp with time zone) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as decfloat(16)) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as decfloat(16)) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as int128) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as int128) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as char(3)) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as char(3)) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(ts at time zone ? as varchar(40)) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(ts at time zone ? as varchar(40)) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as date format ''YYYY-MM-DD'') from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as date format ''YYYY-MM-DD'') from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as integer) is not null') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as integer) is not null') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as varchar(10)) is not null') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as varchar(10)) is not null') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as numeric(10,2)) is not null') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as numeric(10,2)) is not null') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as date) is not null') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as date) is not null') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as dnn) is not null') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as dnn) is not null') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as dv) is not null') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as dv) is not null') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as type of column t.n) is not null') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as type of column t.n) is not null') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(id + ? as varchar(10)) is not null') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(id + ? as varchar(10)) is not null') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(v || ? as varchar(30)) is not null') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(v || ? as varchar(30)) is not null') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? || v as varchar(30)) is not null') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? || v as varchar(30)) is not null') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(case when id = ? then ''a'' else ''b'' end as varchar(5)) is not null') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(case when id = ? then ''a'' else ''b'' end as varchar(5)) is not null') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(case when 1 = 1 then ? else v end as varchar(30)) is not null') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(case when 1 = 1 then ? else v end as varchar(30)) is not null') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(case when 1 = 1 then v else ? end as integer) is not null') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(case when 1 = 1 then v else ? end as integer) is not null') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(case when 1 = 1 then ? else 1 end as varchar(5)) is not null') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(case when 1 = 1 then ? else 1 end as varchar(5)) is not null') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(iif(id = 1, ?, n) as integer) is not null') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(iif(id = 1, ?, n) as integer) is not null') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(iif(? = 1, id, 2) as varchar(5)) is not null') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(iif(? = 1, id, 2) as varchar(5)) is not null') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(coalesce(?, id) as varchar(10)) is not null') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(coalesce(?, id) as varchar(10)) is not null') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(coalesce(v, ?) as varchar(30)) is not null') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(coalesce(v, ?) as varchar(30)) is not null') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(nullif(id, ?) as varchar(10)) is not null') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(nullif(id, ?) as varchar(10)) is not null') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(decode(?, 1, ''x'', ''y'') as varchar(5)) is not null') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(decode(?, 1, ''x'', ''y'') as varchar(5)) is not null') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(decode(id, ?, ''x'', ''y'') as varchar(5)) is not null') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(decode(id, ?, ''x'', ''y'') as varchar(5)) is not null') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(decode(id, 1, ?, v) as varchar(30)) is not null') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(decode(id, 1, ?, v) as varchar(30)) is not null') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(substring(v from ? for ?) as varchar(10)) is not null') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(substring(v from ? for ?) as varchar(10)) is not null') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(trim(? from v) as varchar(10)) is not null') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(trim(? from v) as varchar(10)) is not null') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(upper(v) || ? as varchar(30)) is not null') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(upper(v) || ? as varchar(30)) is not null') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(dateadd(? day to dt) as varchar(30)) is not null') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(dateadd(? day to dt) as varchar(30)) is not null') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(dt + ? as date) is not null') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(dt + ? as date) is not null') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(n * ? as integer) is not null') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(n * ? as integer) is not null') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(abs(?) as integer) is not null') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(abs(?) as integer) is not null') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(char_length(?) as varchar(10)) is not null') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(char_length(?) as varchar(10)) is not null') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(cast(? as integer) as varchar(10)) is not null') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(cast(? as integer) as varchar(10)) is not null') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(case when 1 = 1 then cast(? as integer) else ? end as varchar(10)) is not null') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(case when 1 = 1 then cast(? as integer) else ? end as varchar(10)) is not null') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast((select first 1 id from t where id = ?) as varchar(10)) is not null') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast((select first 1 id from t where id = ?) as varchar(10)) is not null') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as varchar(10) character set utf8) is not null') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as varchar(10) character set utf8) is not null') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as blob sub_type text) is not null') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as blob sub_type text) is not null') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as boolean) is not null') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as boolean) is not null') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as timestamp with time zone) is not null') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as timestamp with time zone) is not null') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as decfloat(16)) is not null') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as decfloat(16)) is not null') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as int128) is not null') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as int128) is not null') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as char(3)) is not null') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as char(3)) is not null') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(ts at time zone ? as varchar(40)) is not null') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(ts at time zone ? as varchar(40)) is not null') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as date format ''YYYY-MM-DD'') is not null') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as date format ''YYYY-MM-DD'') is not null') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(? as integer)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(? as integer)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(? as varchar(10))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(? as varchar(10))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(? as numeric(10,2))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(? as numeric(10,2))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(? as date)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(? as date)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(? as dnn)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(? as dnn)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(? as dv)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(? as dv)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(? as type of column t.n)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(? as type of column t.n)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(id + ? as varchar(10))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(id + ? as varchar(10))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(v || ? as varchar(30))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(v || ? as varchar(30))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(? || v as varchar(30))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(? || v as varchar(30))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(case when id = ? then ''a'' else ''b'' end as varchar(5))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(case when id = ? then ''a'' else ''b'' end as varchar(5))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(case when 1 = 1 then ? else v end as varchar(30))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(case when 1 = 1 then ? else v end as varchar(30))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(case when 1 = 1 then v else ? end as integer)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(case when 1 = 1 then v else ? end as integer)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(case when 1 = 1 then ? else 1 end as varchar(5))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(case when 1 = 1 then ? else 1 end as varchar(5))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(iif(id = 1, ?, n) as integer)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(iif(id = 1, ?, n) as integer)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(iif(? = 1, id, 2) as varchar(5))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(iif(? = 1, id, 2) as varchar(5))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(coalesce(?, id) as varchar(10))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(coalesce(?, id) as varchar(10))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(coalesce(v, ?) as varchar(30))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(coalesce(v, ?) as varchar(30))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(nullif(id, ?) as varchar(10))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(nullif(id, ?) as varchar(10))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(decode(?, 1, ''x'', ''y'') as varchar(5))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(decode(?, 1, ''x'', ''y'') as varchar(5))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(decode(id, ?, ''x'', ''y'') as varchar(5))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(decode(id, ?, ''x'', ''y'') as varchar(5))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(decode(id, 1, ?, v) as varchar(30))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(decode(id, 1, ?, v) as varchar(30))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(substring(v from ? for ?) as varchar(10))') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(substring(v from ? for ?) as varchar(10))') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(trim(? from v) as varchar(10))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(trim(? from v) as varchar(10))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(upper(v) || ? as varchar(30))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(upper(v) || ? as varchar(30))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(dateadd(? day to dt) as varchar(30))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(dateadd(? day to dt) as varchar(30))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(dt + ? as date)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(dt + ? as date)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(n * ? as integer)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(n * ? as integer)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(abs(?) as integer)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(abs(?) as integer)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(char_length(?) as varchar(10))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(char_length(?) as varchar(10))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(cast(? as integer) as varchar(10))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(cast(? as integer) as varchar(10))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(case when 1 = 1 then cast(? as integer) else ? end as varchar(10))') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(case when 1 = 1 then cast(? as integer) else ? end as varchar(10))') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast((select first 1 id from t where id = ?) as varchar(10))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast((select first 1 id from t where id = ?) as varchar(10))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(? as varchar(10) character set utf8)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(? as varchar(10) character set utf8)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(? as blob sub_type text)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(? as blob sub_type text)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(? as boolean)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(? as boolean)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(? as timestamp with time zone)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(? as timestamp with time zone)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(? as decfloat(16))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(? as decfloat(16))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(? as int128)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(? as int128)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(? as char(3))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(? as char(3))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(ts at time zone ? as varchar(40))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(ts at time zone ? as varchar(40))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(? as date format ''YYYY-MM-DD'')') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id = cast(? as date format ''YYYY-MM-DD'')') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(? as integer)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(? as integer)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(? as varchar(10))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(? as varchar(10))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(? as numeric(10,2))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(? as numeric(10,2))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(? as date)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(? as date)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(? as dnn)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(? as dnn)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(? as dv)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(? as dv)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(? as type of column t.n)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(? as type of column t.n)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(id + ? as varchar(10))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(id + ? as varchar(10))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(v || ? as varchar(30))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(v || ? as varchar(30))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(? || v as varchar(30))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(? || v as varchar(30))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(case when id = ? then ''a'' else ''b'' end as varchar(5))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(case when id = ? then ''a'' else ''b'' end as varchar(5))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(case when 1 = 1 then ? else v end as varchar(30))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(case when 1 = 1 then ? else v end as varchar(30))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(case when 1 = 1 then v else ? end as integer)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(case when 1 = 1 then v else ? end as integer)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(case when 1 = 1 then ? else 1 end as varchar(5))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(case when 1 = 1 then ? else 1 end as varchar(5))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(iif(id = 1, ?, n) as integer)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(iif(id = 1, ?, n) as integer)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(iif(? = 1, id, 2) as varchar(5))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(iif(? = 1, id, 2) as varchar(5))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(coalesce(?, id) as varchar(10))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(coalesce(?, id) as varchar(10))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(coalesce(v, ?) as varchar(30))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(coalesce(v, ?) as varchar(30))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(nullif(id, ?) as varchar(10))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(nullif(id, ?) as varchar(10))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(decode(?, 1, ''x'', ''y'') as varchar(5))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(decode(?, 1, ''x'', ''y'') as varchar(5))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(decode(id, ?, ''x'', ''y'') as varchar(5))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(decode(id, ?, ''x'', ''y'') as varchar(5))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(decode(id, 1, ?, v) as varchar(30))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(decode(id, 1, ?, v) as varchar(30))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(substring(v from ? for ?) as varchar(10))') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(substring(v from ? for ?) as varchar(10))') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(trim(? from v) as varchar(10))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(trim(? from v) as varchar(10))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(upper(v) || ? as varchar(30))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(upper(v) || ? as varchar(30))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(dateadd(? day to dt) as varchar(30))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(dateadd(? day to dt) as varchar(30))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(dt + ? as date)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(dt + ? as date)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(n * ? as integer)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(n * ? as integer)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(abs(?) as integer)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(abs(?) as integer)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(char_length(?) as varchar(10))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(char_length(?) as varchar(10))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(cast(? as integer) as varchar(10))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(cast(? as integer) as varchar(10))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(case when 1 = 1 then cast(? as integer) else ? end as varchar(10))') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(case when 1 = 1 then cast(? as integer) else ? end as varchar(10))') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast((select first 1 id from t where id = ?) as varchar(10))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast((select first 1 id from t where id = ?) as varchar(10))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(? as varchar(10) character set utf8)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(? as varchar(10) character set utf8)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(? as blob sub_type text)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(? as blob sub_type text)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(? as boolean)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(? as boolean)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(? as timestamp with time zone)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(? as timestamp with time zone)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(? as decfloat(16))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(? as decfloat(16))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(? as int128)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(? as int128)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(? as char(3))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(? as char(3))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(ts at time zone ? as varchar(40))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(ts at time zone ? as varchar(40))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(? as date format ''YYYY-MM-DD'')') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where v = cast(? as date format ''YYYY-MM-DD'')') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as integer) = ?') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as integer) = ?') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as varchar(10)) = ?') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as varchar(10)) = ?') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as numeric(10,2)) = ?') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as numeric(10,2)) = ?') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as date) = ?') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as date) = ?') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as dnn) = ?') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as dnn) = ?') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as dv) = ?') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as dv) = ?') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as type of column t.n) = ?') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as type of column t.n) = ?') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(id + ? as varchar(10)) = ?') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(id + ? as varchar(10)) = ?') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(v || ? as varchar(30)) = ?') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(v || ? as varchar(30)) = ?') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? || v as varchar(30)) = ?') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? || v as varchar(30)) = ?') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(case when id = ? then ''a'' else ''b'' end as varchar(5)) = ?') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(case when id = ? then ''a'' else ''b'' end as varchar(5)) = ?') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(case when 1 = 1 then ? else v end as varchar(30)) = ?') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(case when 1 = 1 then ? else v end as varchar(30)) = ?') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(case when 1 = 1 then v else ? end as integer) = ?') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(case when 1 = 1 then v else ? end as integer) = ?') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(case when 1 = 1 then ? else 1 end as varchar(5)) = ?') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(case when 1 = 1 then ? else 1 end as varchar(5)) = ?') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(iif(id = 1, ?, n) as integer) = ?') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(iif(id = 1, ?, n) as integer) = ?') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(iif(? = 1, id, 2) as varchar(5)) = ?') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(iif(? = 1, id, 2) as varchar(5)) = ?') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(coalesce(?, id) as varchar(10)) = ?') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(coalesce(?, id) as varchar(10)) = ?') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(coalesce(v, ?) as varchar(30)) = ?') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(coalesce(v, ?) as varchar(30)) = ?') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(nullif(id, ?) as varchar(10)) = ?') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(nullif(id, ?) as varchar(10)) = ?') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(decode(?, 1, ''x'', ''y'') as varchar(5)) = ?') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(decode(?, 1, ''x'', ''y'') as varchar(5)) = ?') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(decode(id, ?, ''x'', ''y'') as varchar(5)) = ?') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(decode(id, ?, ''x'', ''y'') as varchar(5)) = ?') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(decode(id, 1, ?, v) as varchar(30)) = ?') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(decode(id, 1, ?, v) as varchar(30)) = ?') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(substring(v from ? for ?) as varchar(10)) = ?') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(substring(v from ? for ?) as varchar(10)) = ?') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(trim(? from v) as varchar(10)) = ?') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(trim(? from v) as varchar(10)) = ?') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(upper(v) || ? as varchar(30)) = ?') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(upper(v) || ? as varchar(30)) = ?') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(dateadd(? day to dt) as varchar(30)) = ?') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(dateadd(? day to dt) as varchar(30)) = ?') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(dt + ? as date) = ?') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(dt + ? as date) = ?') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(n * ? as integer) = ?') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(n * ? as integer) = ?') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(abs(?) as integer) = ?') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(abs(?) as integer) = ?') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(char_length(?) as varchar(10)) = ?') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(char_length(?) as varchar(10)) = ?') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(cast(? as integer) as varchar(10)) = ?') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(cast(? as integer) as varchar(10)) = ?') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(case when 1 = 1 then cast(? as integer) else ? end as varchar(10)) = ?') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(case when 1 = 1 then cast(? as integer) else ? end as varchar(10)) = ?') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast((select first 1 id from t where id = ?) as varchar(10)) = ?') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast((select first 1 id from t where id = ?) as varchar(10)) = ?') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as varchar(10) character set utf8) = ?') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as varchar(10) character set utf8) = ?') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as blob sub_type text) = ?') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as blob sub_type text) = ?') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as boolean) = ?') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as boolean) = ?') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as timestamp with time zone) = ?') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as timestamp with time zone) = ?') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as decfloat(16)) = ?') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as decfloat(16)) = ?') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as int128) = ?') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as int128) = ?') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as char(3)) = ?') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as char(3)) = ?') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(ts at time zone ? as varchar(40)) = ?') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(ts at time zone ? as varchar(40)) = ?') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as date format ''YYYY-MM-DD'') = ?') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as date format ''YYYY-MM-DD'') = ?') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(dt as varchar(20) format ''YYYY-MM-DD'') = ?') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(dt as varchar(20) format ''YYYY-MM-DD'') = ?') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(? as integer)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(? as integer)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(? as varchar(10))') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(? as varchar(10))') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(? as numeric(10,2))') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(? as numeric(10,2))') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(? as date)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(? as date)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(? as dnn)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(? as dnn)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(? as dv)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(? as dv)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(? as type of column t.n)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(? as type of column t.n)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(id + ? as varchar(10))') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(id + ? as varchar(10))') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(v || ? as varchar(30))') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(v || ? as varchar(30))') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(? || v as varchar(30))') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(? || v as varchar(30))') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(case when id = ? then ''a'' else ''b'' end as varchar(5))') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(case when id = ? then ''a'' else ''b'' end as varchar(5))') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(case when 1 = 1 then ? else v end as varchar(30))') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(case when 1 = 1 then ? else v end as varchar(30))') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(case when 1 = 1 then v else ? end as integer)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(case when 1 = 1 then v else ? end as integer)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(case when 1 = 1 then ? else 1 end as varchar(5))') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(case when 1 = 1 then ? else 1 end as varchar(5))') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(iif(id = 1, ?, n) as integer)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(iif(id = 1, ?, n) as integer)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(iif(? = 1, id, 2) as varchar(5))') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(iif(? = 1, id, 2) as varchar(5))') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(coalesce(?, id) as varchar(10))') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(coalesce(?, id) as varchar(10))') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(coalesce(v, ?) as varchar(30))') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(coalesce(v, ?) as varchar(30))') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(nullif(id, ?) as varchar(10))') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(nullif(id, ?) as varchar(10))') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(decode(?, 1, ''x'', ''y'') as varchar(5))') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(decode(?, 1, ''x'', ''y'') as varchar(5))') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(decode(id, ?, ''x'', ''y'') as varchar(5))') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(decode(id, ?, ''x'', ''y'') as varchar(5))') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(decode(id, 1, ?, v) as varchar(30))') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(decode(id, 1, ?, v) as varchar(30))') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(substring(v from ? for ?) as varchar(10))') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(substring(v from ? for ?) as varchar(10))') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(trim(? from v) as varchar(10))') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(trim(? from v) as varchar(10))') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(upper(v) || ? as varchar(30))') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(upper(v) || ? as varchar(30))') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(dateadd(? day to dt) as varchar(30))') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(dateadd(? day to dt) as varchar(30))') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(dt + ? as date)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(dt + ? as date)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(n * ? as integer)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(n * ? as integer)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(abs(?) as integer)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(abs(?) as integer)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(char_length(?) as varchar(10))') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(char_length(?) as varchar(10))') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(cast(? as integer) as varchar(10))') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(cast(? as integer) as varchar(10))') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(case when 1 = 1 then cast(? as integer) else ? end as varchar(10))') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(case when 1 = 1 then cast(? as integer) else ? end as varchar(10))') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast((select first 1 id from t where id = ?) as varchar(10))') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast((select first 1 id from t where id = ?) as varchar(10))') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(? as varchar(10) character set utf8)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(? as varchar(10) character set utf8)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(? as blob sub_type text)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(? as blob sub_type text)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(? as boolean)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(? as boolean)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(? as timestamp with time zone)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(? as timestamp with time zone)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(? as decfloat(16))') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(? as decfloat(16))') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(? as int128)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(? as int128)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(? as char(3))') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(? as char(3))') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(ts at time zone ? as varchar(40))') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(ts at time zone ? as varchar(40))') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(? as date format ''YYYY-MM-DD'')') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(? as date format ''YYYY-MM-DD'')') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(dt as varchar(20) format ''YYYY-MM-DD'')') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where ? = cast(dt as varchar(20) format ''YYYY-MM-DD'')') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as integer) in (?, ''x'')') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as integer) in (?, ''x'')') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as varchar(10)) in (?, ''x'')') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as varchar(10)) in (?, ''x'')') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as numeric(10,2)) in (?, ''x'')') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as numeric(10,2)) in (?, ''x'')') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as date) in (?, ''x'')') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as date) in (?, ''x'')') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as dnn) in (?, ''x'')') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as dnn) in (?, ''x'')') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as dv) in (?, ''x'')') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as dv) in (?, ''x'')') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as type of column t.n) in (?, ''x'')') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as type of column t.n) in (?, ''x'')') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(id + ? as varchar(10)) in (?, ''x'')') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(id + ? as varchar(10)) in (?, ''x'')') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(v || ? as varchar(30)) in (?, ''x'')') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(v || ? as varchar(30)) in (?, ''x'')') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? || v as varchar(30)) in (?, ''x'')') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? || v as varchar(30)) in (?, ''x'')') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(case when id = ? then ''a'' else ''b'' end as varchar(5)) in (?, ''x'')') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(case when id = ? then ''a'' else ''b'' end as varchar(5)) in (?, ''x'')') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(case when 1 = 1 then ? else v end as varchar(30)) in (?, ''x'')') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(case when 1 = 1 then ? else v end as varchar(30)) in (?, ''x'')') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(case when 1 = 1 then v else ? end as integer) in (?, ''x'')') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(case when 1 = 1 then v else ? end as integer) in (?, ''x'')') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(case when 1 = 1 then ? else 1 end as varchar(5)) in (?, ''x'')') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(case when 1 = 1 then ? else 1 end as varchar(5)) in (?, ''x'')') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(iif(id = 1, ?, n) as integer) in (?, ''x'')') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(iif(id = 1, ?, n) as integer) in (?, ''x'')') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(iif(? = 1, id, 2) as varchar(5)) in (?, ''x'')') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(iif(? = 1, id, 2) as varchar(5)) in (?, ''x'')') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(coalesce(?, id) as varchar(10)) in (?, ''x'')') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(coalesce(?, id) as varchar(10)) in (?, ''x'')') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(coalesce(v, ?) as varchar(30)) in (?, ''x'')') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(coalesce(v, ?) as varchar(30)) in (?, ''x'')') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(nullif(id, ?) as varchar(10)) in (?, ''x'')') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(nullif(id, ?) as varchar(10)) in (?, ''x'')') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(decode(?, 1, ''x'', ''y'') as varchar(5)) in (?, ''x'')') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(decode(?, 1, ''x'', ''y'') as varchar(5)) in (?, ''x'')') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(decode(id, ?, ''x'', ''y'') as varchar(5)) in (?, ''x'')') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(decode(id, ?, ''x'', ''y'') as varchar(5)) in (?, ''x'')') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(decode(id, 1, ?, v) as varchar(30)) in (?, ''x'')') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(decode(id, 1, ?, v) as varchar(30)) in (?, ''x'')') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(substring(v from ? for ?) as varchar(10)) in (?, ''x'')') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(substring(v from ? for ?) as varchar(10)) in (?, ''x'')') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(trim(? from v) as varchar(10)) in (?, ''x'')') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(trim(? from v) as varchar(10)) in (?, ''x'')') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(upper(v) || ? as varchar(30)) in (?, ''x'')') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(upper(v) || ? as varchar(30)) in (?, ''x'')') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(dateadd(? day to dt) as varchar(30)) in (?, ''x'')') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(dateadd(? day to dt) as varchar(30)) in (?, ''x'')') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(dt + ? as date) in (?, ''x'')') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(dt + ? as date) in (?, ''x'')') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(n * ? as integer) in (?, ''x'')') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(n * ? as integer) in (?, ''x'')') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(abs(?) as integer) in (?, ''x'')') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(abs(?) as integer) in (?, ''x'')') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(char_length(?) as varchar(10)) in (?, ''x'')') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(char_length(?) as varchar(10)) in (?, ''x'')') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(cast(? as integer) as varchar(10)) in (?, ''x'')') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(cast(? as integer) as varchar(10)) in (?, ''x'')') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(case when 1 = 1 then cast(? as integer) else ? end as varchar(10)) in (?, ''x'')') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(case when 1 = 1 then cast(? as integer) else ? end as varchar(10)) in (?, ''x'')') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast((select first 1 id from t where id = ?) as varchar(10)) in (?, ''x'')') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast((select first 1 id from t where id = ?) as varchar(10)) in (?, ''x'')') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as varchar(10) character set utf8) in (?, ''x'')') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as varchar(10) character set utf8) in (?, ''x'')') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as blob sub_type text) in (?, ''x'')') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as blob sub_type text) in (?, ''x'')') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as boolean) in (?, ''x'')') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as boolean) in (?, ''x'')') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as timestamp with time zone) in (?, ''x'')') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as timestamp with time zone) in (?, ''x'')') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as decfloat(16)) in (?, ''x'')') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as decfloat(16)) in (?, ''x'')') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as int128) in (?, ''x'')') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as int128) in (?, ''x'')') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as char(3)) in (?, ''x'')') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as char(3)) in (?, ''x'')') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(ts at time zone ? as varchar(40)) in (?, ''x'')') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(ts at time zone ? as varchar(40)) in (?, ''x'')') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as date format ''YYYY-MM-DD'') in (?, ''x'')') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as date format ''YYYY-MM-DD'') in (?, ''x'')') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(dt as varchar(20) format ''YYYY-MM-DD'') in (?, ''x'')') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(dt as varchar(20) format ''YYYY-MM-DD'') in (?, ''x'')') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(? as integer), ?)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(? as integer), ?)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(? as varchar(10)), ?)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(? as varchar(10)), ?)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(? as numeric(10,2)), ?)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(? as numeric(10,2)), ?)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(? as date), ?)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(? as date), ?)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(? as dnn), ?)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(? as dnn), ?)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(? as dv), ?)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(? as dv), ?)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(? as type of column t.n), ?)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(? as type of column t.n), ?)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(id + ? as varchar(10)), ?)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(id + ? as varchar(10)), ?)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(v || ? as varchar(30)), ?)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(v || ? as varchar(30)), ?)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(? || v as varchar(30)), ?)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(? || v as varchar(30)), ?)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(case when id = ? then ''a'' else ''b'' end as varchar(5)), ?)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(case when id = ? then ''a'' else ''b'' end as varchar(5)), ?)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(case when 1 = 1 then ? else v end as varchar(30)), ?)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(case when 1 = 1 then ? else v end as varchar(30)), ?)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(case when 1 = 1 then v else ? end as integer), ?)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(case when 1 = 1 then v else ? end as integer), ?)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(case when 1 = 1 then ? else 1 end as varchar(5)), ?)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(case when 1 = 1 then ? else 1 end as varchar(5)), ?)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(iif(id = 1, ?, n) as integer), ?)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(iif(id = 1, ?, n) as integer), ?)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(iif(? = 1, id, 2) as varchar(5)), ?)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(iif(? = 1, id, 2) as varchar(5)), ?)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(coalesce(?, id) as varchar(10)), ?)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(coalesce(?, id) as varchar(10)), ?)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(coalesce(v, ?) as varchar(30)), ?)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(coalesce(v, ?) as varchar(30)), ?)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(nullif(id, ?) as varchar(10)), ?)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(nullif(id, ?) as varchar(10)), ?)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(decode(?, 1, ''x'', ''y'') as varchar(5)), ?)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(decode(?, 1, ''x'', ''y'') as varchar(5)), ?)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(decode(id, ?, ''x'', ''y'') as varchar(5)), ?)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(decode(id, ?, ''x'', ''y'') as varchar(5)), ?)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(decode(id, 1, ?, v) as varchar(30)), ?)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(decode(id, 1, ?, v) as varchar(30)), ?)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(substring(v from ? for ?) as varchar(10)), ?)') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(substring(v from ? for ?) as varchar(10)), ?)') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(trim(? from v) as varchar(10)), ?)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(trim(? from v) as varchar(10)), ?)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(upper(v) || ? as varchar(30)), ?)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(upper(v) || ? as varchar(30)), ?)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(dateadd(? day to dt) as varchar(30)), ?)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(dateadd(? day to dt) as varchar(30)), ?)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(dt + ? as date), ?)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(dt + ? as date), ?)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(n * ? as integer), ?)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(n * ? as integer), ?)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(abs(?) as integer), ?)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(abs(?) as integer), ?)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(char_length(?) as varchar(10)), ?)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(char_length(?) as varchar(10)), ?)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(cast(? as integer) as varchar(10)), ?)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(cast(? as integer) as varchar(10)), ?)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(case when 1 = 1 then cast(? as integer) else ? end as varchar(10)), ?)') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(case when 1 = 1 then cast(? as integer) else ? end as varchar(10)), ?)') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast((select first 1 id from t where id = ?) as varchar(10)), ?)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast((select first 1 id from t where id = ?) as varchar(10)), ?)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(? as varchar(10) character set utf8), ?)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(? as varchar(10) character set utf8), ?)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(? as blob sub_type text), ?)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(? as blob sub_type text), ?)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(? as boolean), ?)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(? as boolean), ?)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(? as timestamp with time zone), ?)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(? as timestamp with time zone), ?)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(? as decfloat(16)), ?)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(? as decfloat(16)), ?)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(? as int128), ?)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(? as int128), ?)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(? as char(3)), ?)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(? as char(3)), ?)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(ts at time zone ? as varchar(40)), ?)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(ts at time zone ? as varchar(40)), ?)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(? as date format ''YYYY-MM-DD''), ?)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(? as date format ''YYYY-MM-DD''), ?)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(dt as varchar(20) format ''YYYY-MM-DD''), ?)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where id in (cast(dt as varchar(20) format ''YYYY-MM-DD''), ?)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as integer) between ? and ?') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as integer) between ? and ?') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as varchar(10)) between ? and ?') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as varchar(10)) between ? and ?') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as numeric(10,2)) between ? and ?') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as numeric(10,2)) between ? and ?') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as date) between ? and ?') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as date) between ? and ?') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as dnn) between ? and ?') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as dnn) between ? and ?') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as dv) between ? and ?') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as dv) between ? and ?') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as type of column t.n) between ? and ?') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as type of column t.n) between ? and ?') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(id + ? as varchar(10)) between ? and ?') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(id + ? as varchar(10)) between ? and ?') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(v || ? as varchar(30)) between ? and ?') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(v || ? as varchar(30)) between ? and ?') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? || v as varchar(30)) between ? and ?') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? || v as varchar(30)) between ? and ?') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(case when id = ? then ''a'' else ''b'' end as varchar(5)) between ? and ?') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(case when id = ? then ''a'' else ''b'' end as varchar(5)) between ? and ?') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(case when 1 = 1 then ? else v end as varchar(30)) between ? and ?') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(case when 1 = 1 then ? else v end as varchar(30)) between ? and ?') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(case when 1 = 1 then v else ? end as integer) between ? and ?') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(case when 1 = 1 then v else ? end as integer) between ? and ?') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(case when 1 = 1 then ? else 1 end as varchar(5)) between ? and ?') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(case when 1 = 1 then ? else 1 end as varchar(5)) between ? and ?') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(iif(id = 1, ?, n) as integer) between ? and ?') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(iif(id = 1, ?, n) as integer) between ? and ?') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(iif(? = 1, id, 2) as varchar(5)) between ? and ?') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(iif(? = 1, id, 2) as varchar(5)) between ? and ?') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(coalesce(?, id) as varchar(10)) between ? and ?') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(coalesce(?, id) as varchar(10)) between ? and ?') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(coalesce(v, ?) as varchar(30)) between ? and ?') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(coalesce(v, ?) as varchar(30)) between ? and ?') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(nullif(id, ?) as varchar(10)) between ? and ?') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(nullif(id, ?) as varchar(10)) between ? and ?') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(decode(?, 1, ''x'', ''y'') as varchar(5)) between ? and ?') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(decode(?, 1, ''x'', ''y'') as varchar(5)) between ? and ?') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(decode(id, ?, ''x'', ''y'') as varchar(5)) between ? and ?') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(decode(id, ?, ''x'', ''y'') as varchar(5)) between ? and ?') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(decode(id, 1, ?, v) as varchar(30)) between ? and ?') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(decode(id, 1, ?, v) as varchar(30)) between ? and ?') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(substring(v from ? for ?) as varchar(10)) between ? and ?') (1, 1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(substring(v from ? for ?) as varchar(10)) between ? and ?') ('1', '1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(trim(? from v) as varchar(10)) between ? and ?') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(trim(? from v) as varchar(10)) between ? and ?') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(upper(v) || ? as varchar(30)) between ? and ?') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(upper(v) || ? as varchar(30)) between ? and ?') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(dateadd(? day to dt) as varchar(30)) between ? and ?') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(dateadd(? day to dt) as varchar(30)) between ? and ?') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(dt + ? as date) between ? and ?') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(dt + ? as date) between ? and ?') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(n * ? as integer) between ? and ?') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(n * ? as integer) between ? and ?') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(abs(?) as integer) between ? and ?') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(abs(?) as integer) between ? and ?') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(char_length(?) as varchar(10)) between ? and ?') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(char_length(?) as varchar(10)) between ? and ?') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(cast(? as integer) as varchar(10)) between ? and ?') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(cast(? as integer) as varchar(10)) between ? and ?') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(case when 1 = 1 then cast(? as integer) else ? end as varchar(10)) between ? and ?') (1, 1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(case when 1 = 1 then cast(? as integer) else ? end as varchar(10)) between ? and ?') ('1', '1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast((select first 1 id from t where id = ?) as varchar(10)) between ? and ?') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast((select first 1 id from t where id = ?) as varchar(10)) between ? and ?') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as varchar(10) character set utf8) between ? and ?') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as varchar(10) character set utf8) between ? and ?') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as blob sub_type text) between ? and ?') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as blob sub_type text) between ? and ?') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as boolean) between ? and ?') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as boolean) between ? and ?') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as timestamp with time zone) between ? and ?') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as timestamp with time zone) between ? and ?') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as decfloat(16)) between ? and ?') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as decfloat(16)) between ? and ?') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as int128) between ? and ?') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as int128) between ? and ?') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as char(3)) between ? and ?') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as char(3)) between ? and ?') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(ts at time zone ? as varchar(40)) between ? and ?') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(ts at time zone ? as varchar(40)) between ? and ?') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as date format ''YYYY-MM-DD'') between ? and ?') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(? as date format ''YYYY-MM-DD'') between ? and ?') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(dt as varchar(20) format ''YYYY-MM-DD'') between ? and ?') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where cast(dt as varchar(20) format ''YYYY-MM-DD'') between ? and ?') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(? as integer), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(? as integer), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(? as varchar(10)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(? as varchar(10)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(? as numeric(10,2)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(? as numeric(10,2)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(? as date), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(? as date), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(? as dnn), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(? as dnn), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(? as dv), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(? as dv), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(? as type of column t.n), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(? as type of column t.n), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(id + ? as varchar(10)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(id + ? as varchar(10)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(v || ? as varchar(30)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(v || ? as varchar(30)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(? || v as varchar(30)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(? || v as varchar(30)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(case when id = ? then ''a'' else ''b'' end as varchar(5)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(case when id = ? then ''a'' else ''b'' end as varchar(5)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(case when 1 = 1 then ? else v end as varchar(30)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(case when 1 = 1 then ? else v end as varchar(30)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(case when 1 = 1 then v else ? end as integer), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(case when 1 = 1 then v else ? end as integer), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(case when 1 = 1 then ? else 1 end as varchar(5)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(case when 1 = 1 then ? else 1 end as varchar(5)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(iif(id = 1, ?, n) as integer), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(iif(id = 1, ?, n) as integer), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(iif(? = 1, id, 2) as varchar(5)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(iif(? = 1, id, 2) as varchar(5)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(coalesce(?, id) as varchar(10)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(coalesce(?, id) as varchar(10)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(coalesce(v, ?) as varchar(30)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(coalesce(v, ?) as varchar(30)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(nullif(id, ?) as varchar(10)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(nullif(id, ?) as varchar(10)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(decode(?, 1, ''x'', ''y'') as varchar(5)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(decode(?, 1, ''x'', ''y'') as varchar(5)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(decode(id, ?, ''x'', ''y'') as varchar(5)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(decode(id, ?, ''x'', ''y'') as varchar(5)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(decode(id, 1, ?, v) as varchar(30)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(decode(id, 1, ?, v) as varchar(30)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(substring(v from ? for ?) as varchar(10)), ?) from t') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(substring(v from ? for ?) as varchar(10)), ?) from t') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(trim(? from v) as varchar(10)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(trim(? from v) as varchar(10)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(upper(v) || ? as varchar(30)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(upper(v) || ? as varchar(30)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(dateadd(? day to dt) as varchar(30)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(dateadd(? day to dt) as varchar(30)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(dt + ? as date), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(dt + ? as date), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(n * ? as integer), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(n * ? as integer), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(abs(?) as integer), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(abs(?) as integer), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(char_length(?) as varchar(10)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(char_length(?) as varchar(10)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(cast(? as integer) as varchar(10)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(cast(? as integer) as varchar(10)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(case when 1 = 1 then cast(? as integer) else ? end as varchar(10)), ?) from t') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(case when 1 = 1 then cast(? as integer) else ? end as varchar(10)), ?) from t') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast((select first 1 id from t where id = ?) as varchar(10)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast((select first 1 id from t where id = ?) as varchar(10)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(? as varchar(10) character set utf8), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(? as varchar(10) character set utf8), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(? as blob sub_type text), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(? as blob sub_type text), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(? as boolean), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(? as boolean), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(? as timestamp with time zone), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(? as timestamp with time zone), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(? as decfloat(16)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(? as decfloat(16)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(? as int128), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(? as int128), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(? as char(3)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(? as char(3)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(ts at time zone ? as varchar(40)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(ts at time zone ? as varchar(40)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(? as date format ''YYYY-MM-DD''), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(? as date format ''YYYY-MM-DD''), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(dt as varchar(20) format ''YYYY-MM-DD''), ?) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select coalesce(cast(dt as varchar(20) format ''YYYY-MM-DD''), ?) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(? as integer) else ? end from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(? as integer) else ? end from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(? as varchar(10)) else ? end from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(? as varchar(10)) else ? end from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(? as numeric(10,2)) else ? end from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(? as numeric(10,2)) else ? end from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(? as date) else ? end from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(? as date) else ? end from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(? as dnn) else ? end from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(? as dnn) else ? end from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(? as dv) else ? end from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(? as dv) else ? end from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(? as type of column t.n) else ? end from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(? as type of column t.n) else ? end from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(id + ? as varchar(10)) else ? end from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(id + ? as varchar(10)) else ? end from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(v || ? as varchar(30)) else ? end from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(v || ? as varchar(30)) else ? end from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(? || v as varchar(30)) else ? end from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(? || v as varchar(30)) else ? end from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(case when id = ? then ''a'' else ''b'' end as varchar(5)) else ? end from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(case when id = ? then ''a'' else ''b'' end as varchar(5)) else ? end from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(case when 1 = 1 then ? else v end as varchar(30)) else ? end from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(case when 1 = 1 then ? else v end as varchar(30)) else ? end from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(case when 1 = 1 then v else ? end as integer) else ? end from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(case when 1 = 1 then v else ? end as integer) else ? end from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(case when 1 = 1 then ? else 1 end as varchar(5)) else ? end from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(case when 1 = 1 then ? else 1 end as varchar(5)) else ? end from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(iif(id = 1, ?, n) as integer) else ? end from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(iif(id = 1, ?, n) as integer) else ? end from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(iif(? = 1, id, 2) as varchar(5)) else ? end from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(iif(? = 1, id, 2) as varchar(5)) else ? end from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(coalesce(?, id) as varchar(10)) else ? end from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(coalesce(?, id) as varchar(10)) else ? end from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(coalesce(v, ?) as varchar(30)) else ? end from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(coalesce(v, ?) as varchar(30)) else ? end from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(nullif(id, ?) as varchar(10)) else ? end from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(nullif(id, ?) as varchar(10)) else ? end from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(decode(?, 1, ''x'', ''y'') as varchar(5)) else ? end from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(decode(?, 1, ''x'', ''y'') as varchar(5)) else ? end from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(decode(id, ?, ''x'', ''y'') as varchar(5)) else ? end from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(decode(id, ?, ''x'', ''y'') as varchar(5)) else ? end from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(decode(id, 1, ?, v) as varchar(30)) else ? end from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(decode(id, 1, ?, v) as varchar(30)) else ? end from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(substring(v from ? for ?) as varchar(10)) else ? end from t') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(substring(v from ? for ?) as varchar(10)) else ? end from t') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(trim(? from v) as varchar(10)) else ? end from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(trim(? from v) as varchar(10)) else ? end from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(upper(v) || ? as varchar(30)) else ? end from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(upper(v) || ? as varchar(30)) else ? end from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(dateadd(? day to dt) as varchar(30)) else ? end from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(dateadd(? day to dt) as varchar(30)) else ? end from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(dt + ? as date) else ? end from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(dt + ? as date) else ? end from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(n * ? as integer) else ? end from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(n * ? as integer) else ? end from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(abs(?) as integer) else ? end from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(abs(?) as integer) else ? end from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(char_length(?) as varchar(10)) else ? end from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(char_length(?) as varchar(10)) else ? end from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(cast(? as integer) as varchar(10)) else ? end from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(cast(? as integer) as varchar(10)) else ? end from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(case when 1 = 1 then cast(? as integer) else ? end as varchar(10)) else ? end from t') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(case when 1 = 1 then cast(? as integer) else ? end as varchar(10)) else ? end from t') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast((select first 1 id from t where id = ?) as varchar(10)) else ? end from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast((select first 1 id from t where id = ?) as varchar(10)) else ? end from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(? as varchar(10) character set utf8) else ? end from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(? as varchar(10) character set utf8) else ? end from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(? as blob sub_type text) else ? end from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(? as blob sub_type text) else ? end from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(? as boolean) else ? end from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(? as boolean) else ? end from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(? as timestamp with time zone) else ? end from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(? as timestamp with time zone) else ? end from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(? as decfloat(16)) else ? end from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(? as decfloat(16)) else ? end from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(? as int128) else ? end from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(? as int128) else ? end from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(? as char(3)) else ? end from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(? as char(3)) else ? end from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(ts at time zone ? as varchar(40)) else ? end from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(ts at time zone ? as varchar(40)) else ? end from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(? as date format ''YYYY-MM-DD'') else ? end from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(? as date format ''YYYY-MM-DD'') else ? end from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(dt as varchar(20) format ''YYYY-MM-DD'') else ? end from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select case when 1 = 1 then cast(dt as varchar(20) format ''YYYY-MM-DD'') else ? end from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(? as integer), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(? as integer), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(? as varchar(10)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(? as varchar(10)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(? as numeric(10,2)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(? as numeric(10,2)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(? as date), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(? as date), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(? as dnn), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(? as dnn), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(? as dv), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(? as dv), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(? as type of column t.n), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(? as type of column t.n), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(id + ? as varchar(10)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(id + ? as varchar(10)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(v || ? as varchar(30)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(v || ? as varchar(30)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(? || v as varchar(30)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(? || v as varchar(30)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(case when id = ? then ''a'' else ''b'' end as varchar(5)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(case when id = ? then ''a'' else ''b'' end as varchar(5)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(case when 1 = 1 then ? else v end as varchar(30)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(case when 1 = 1 then ? else v end as varchar(30)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(case when 1 = 1 then v else ? end as integer), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(case when 1 = 1 then v else ? end as integer), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(case when 1 = 1 then ? else 1 end as varchar(5)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(case when 1 = 1 then ? else 1 end as varchar(5)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(iif(id = 1, ?, n) as integer), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(iif(id = 1, ?, n) as integer), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(iif(? = 1, id, 2) as varchar(5)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(iif(? = 1, id, 2) as varchar(5)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(coalesce(?, id) as varchar(10)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(coalesce(?, id) as varchar(10)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(coalesce(v, ?) as varchar(30)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(coalesce(v, ?) as varchar(30)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(nullif(id, ?) as varchar(10)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(nullif(id, ?) as varchar(10)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(decode(?, 1, ''x'', ''y'') as varchar(5)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(decode(?, 1, ''x'', ''y'') as varchar(5)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(decode(id, ?, ''x'', ''y'') as varchar(5)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(decode(id, ?, ''x'', ''y'') as varchar(5)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(decode(id, 1, ?, v) as varchar(30)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(decode(id, 1, ?, v) as varchar(30)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(substring(v from ? for ?) as varchar(10)), ?) from t') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(substring(v from ? for ?) as varchar(10)), ?) from t') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(trim(? from v) as varchar(10)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(trim(? from v) as varchar(10)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(upper(v) || ? as varchar(30)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(upper(v) || ? as varchar(30)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(dateadd(? day to dt) as varchar(30)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(dateadd(? day to dt) as varchar(30)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(dt + ? as date), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(dt + ? as date), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(n * ? as integer), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(n * ? as integer), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(abs(?) as integer), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(abs(?) as integer), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(char_length(?) as varchar(10)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(char_length(?) as varchar(10)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(cast(? as integer) as varchar(10)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(cast(? as integer) as varchar(10)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(case when 1 = 1 then cast(? as integer) else ? end as varchar(10)), ?) from t') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(case when 1 = 1 then cast(? as integer) else ? end as varchar(10)), ?) from t') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast((select first 1 id from t where id = ?) as varchar(10)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast((select first 1 id from t where id = ?) as varchar(10)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(? as varchar(10) character set utf8), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(? as varchar(10) character set utf8), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(? as blob sub_type text), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(? as blob sub_type text), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(? as boolean), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(? as boolean), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(? as timestamp with time zone), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(? as timestamp with time zone), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(? as decfloat(16)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(? as decfloat(16)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(? as int128), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(? as int128), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(? as char(3)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(? as char(3)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(ts at time zone ? as varchar(40)), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(ts at time zone ? as varchar(40)), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(? as date format ''YYYY-MM-DD''), ?) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(? as date format ''YYYY-MM-DD''), ?) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(dt as varchar(20) format ''YYYY-MM-DD''), ?) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select iif(id = 1, cast(dt as varchar(20) format ''YYYY-MM-DD''), ?) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as integer) || ? from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as integer) || ? from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as varchar(10)) || ? from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as varchar(10)) || ? from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as numeric(10,2)) || ? from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as numeric(10,2)) || ? from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as date) || ? from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as date) || ? from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as dnn) || ? from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as dnn) || ? from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as dv) || ? from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as dv) || ? from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as type of column t.n) || ? from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as type of column t.n) || ? from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(id + ? as varchar(10)) || ? from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(id + ? as varchar(10)) || ? from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(v || ? as varchar(30)) || ? from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(v || ? as varchar(30)) || ? from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? || v as varchar(30)) || ? from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? || v as varchar(30)) || ? from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when id = ? then ''a'' else ''b'' end as varchar(5)) || ? from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when id = ? then ''a'' else ''b'' end as varchar(5)) || ? from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then ? else v end as varchar(30)) || ? from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then ? else v end as varchar(30)) || ? from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then v else ? end as integer) || ? from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then v else ? end as integer) || ? from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then ? else 1 end as varchar(5)) || ? from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then ? else 1 end as varchar(5)) || ? from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(iif(id = 1, ?, n) as integer) || ? from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(iif(id = 1, ?, n) as integer) || ? from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(iif(? = 1, id, 2) as varchar(5)) || ? from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(iif(? = 1, id, 2) as varchar(5)) || ? from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(coalesce(?, id) as varchar(10)) || ? from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(coalesce(?, id) as varchar(10)) || ? from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(coalesce(v, ?) as varchar(30)) || ? from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(coalesce(v, ?) as varchar(30)) || ? from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(nullif(id, ?) as varchar(10)) || ? from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(nullif(id, ?) as varchar(10)) || ? from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(decode(?, 1, ''x'', ''y'') as varchar(5)) || ? from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(decode(?, 1, ''x'', ''y'') as varchar(5)) || ? from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(decode(id, ?, ''x'', ''y'') as varchar(5)) || ? from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(decode(id, ?, ''x'', ''y'') as varchar(5)) || ? from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(decode(id, 1, ?, v) as varchar(30)) || ? from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(decode(id, 1, ?, v) as varchar(30)) || ? from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(substring(v from ? for ?) as varchar(10)) || ? from t') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(substring(v from ? for ?) as varchar(10)) || ? from t') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(trim(? from v) as varchar(10)) || ? from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(trim(? from v) as varchar(10)) || ? from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(upper(v) || ? as varchar(30)) || ? from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(upper(v) || ? as varchar(30)) || ? from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(dateadd(? day to dt) as varchar(30)) || ? from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(dateadd(? day to dt) as varchar(30)) || ? from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(dt + ? as date) || ? from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(dt + ? as date) || ? from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(n * ? as integer) || ? from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(n * ? as integer) || ? from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(abs(?) as integer) || ? from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(abs(?) as integer) || ? from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(char_length(?) as varchar(10)) || ? from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(char_length(?) as varchar(10)) || ? from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(cast(? as integer) as varchar(10)) || ? from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(cast(? as integer) as varchar(10)) || ? from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then cast(? as integer) else ? end as varchar(10)) || ? from t') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then cast(? as integer) else ? end as varchar(10)) || ? from t') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast((select first 1 id from t where id = ?) as varchar(10)) || ? from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast((select first 1 id from t where id = ?) as varchar(10)) || ? from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as varchar(10) character set utf8) || ? from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as varchar(10) character set utf8) || ? from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as blob sub_type text) || ? from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as blob sub_type text) || ? from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as boolean) || ? from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as boolean) || ? from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as timestamp with time zone) || ? from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as timestamp with time zone) || ? from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as decfloat(16)) || ? from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as decfloat(16)) || ? from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as int128) || ? from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as int128) || ? from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as char(3)) || ? from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as char(3)) || ? from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(ts at time zone ? as varchar(40)) || ? from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(ts at time zone ? as varchar(40)) || ? from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as date format ''YYYY-MM-DD'') || ? from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(? as date format ''YYYY-MM-DD'') || ? from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(dt as varchar(20) format ''YYYY-MM-DD'') || ? from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(dt as varchar(20) format ''YYYY-MM-DD'') || ? from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(? as integer)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(? as integer)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(? as varchar(10))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(? as varchar(10))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(? as numeric(10,2))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(? as numeric(10,2))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(? as date)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(? as date)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(? as dnn)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(? as dnn)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(? as dv)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(? as dv)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(? as type of column t.n)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(? as type of column t.n)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(id + ? as varchar(10))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(id + ? as varchar(10))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(v || ? as varchar(30))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(v || ? as varchar(30))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(? || v as varchar(30))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(? || v as varchar(30))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(case when id = ? then ''a'' else ''b'' end as varchar(5))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(case when id = ? then ''a'' else ''b'' end as varchar(5))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(case when 1 = 1 then ? else v end as varchar(30))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(case when 1 = 1 then ? else v end as varchar(30))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(case when 1 = 1 then v else ? end as integer)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(case when 1 = 1 then v else ? end as integer)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(case when 1 = 1 then ? else 1 end as varchar(5))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(case when 1 = 1 then ? else 1 end as varchar(5))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(iif(id = 1, ?, n) as integer)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(iif(id = 1, ?, n) as integer)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(iif(? = 1, id, 2) as varchar(5))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(iif(? = 1, id, 2) as varchar(5))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(coalesce(?, id) as varchar(10))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(coalesce(?, id) as varchar(10))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(coalesce(v, ?) as varchar(30))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(coalesce(v, ?) as varchar(30))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(nullif(id, ?) as varchar(10))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(nullif(id, ?) as varchar(10))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(decode(?, 1, ''x'', ''y'') as varchar(5))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(decode(?, 1, ''x'', ''y'') as varchar(5))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(decode(id, ?, ''x'', ''y'') as varchar(5))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(decode(id, ?, ''x'', ''y'') as varchar(5))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(decode(id, 1, ?, v) as varchar(30))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(decode(id, 1, ?, v) as varchar(30))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(substring(v from ? for ?) as varchar(10))') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(substring(v from ? for ?) as varchar(10))') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(trim(? from v) as varchar(10))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(trim(? from v) as varchar(10))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(upper(v) || ? as varchar(30))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(upper(v) || ? as varchar(30))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(dateadd(? day to dt) as varchar(30))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(dateadd(? day to dt) as varchar(30))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(dt + ? as date)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(dt + ? as date)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(n * ? as integer)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(n * ? as integer)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(abs(?) as integer)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(abs(?) as integer)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(char_length(?) as varchar(10))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(char_length(?) as varchar(10))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(cast(? as integer) as varchar(10))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(cast(? as integer) as varchar(10))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(case when 1 = 1 then cast(? as integer) else ? end as varchar(10))') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(case when 1 = 1 then cast(? as integer) else ? end as varchar(10))') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast((select first 1 id from t where id = ?) as varchar(10))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast((select first 1 id from t where id = ?) as varchar(10))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(? as varchar(10) character set utf8)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(? as varchar(10) character set utf8)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(? as blob sub_type text)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(? as blob sub_type text)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(? as boolean)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(? as boolean)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(? as timestamp with time zone)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(? as timestamp with time zone)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(? as decfloat(16))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(? as decfloat(16))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(? as int128)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(? as int128)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(? as char(3))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(? as char(3))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(ts at time zone ? as varchar(40))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(ts at time zone ? as varchar(40))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(? as date format ''YYYY-MM-DD'')') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t order by cast(? as date format ''YYYY-MM-DD'')') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(? as integer)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(? as integer)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(? as varchar(10))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(? as varchar(10))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(? as numeric(10,2))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(? as numeric(10,2))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(? as date)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(? as date)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(? as dnn)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(? as dnn)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(? as dv)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(? as dv)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(? as type of column t.n)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(? as type of column t.n)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(id + ? as varchar(10))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(id + ? as varchar(10))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(v || ? as varchar(30))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(v || ? as varchar(30))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(? || v as varchar(30))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(? || v as varchar(30))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(case when id = ? then ''a'' else ''b'' end as varchar(5))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(case when id = ? then ''a'' else ''b'' end as varchar(5))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(case when 1 = 1 then ? else v end as varchar(30))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(case when 1 = 1 then ? else v end as varchar(30))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(case when 1 = 1 then v else ? end as integer)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(case when 1 = 1 then v else ? end as integer)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(case when 1 = 1 then ? else 1 end as varchar(5))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(case when 1 = 1 then ? else 1 end as varchar(5))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(iif(id = 1, ?, n) as integer)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(iif(id = 1, ?, n) as integer)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(iif(? = 1, id, 2) as varchar(5))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(iif(? = 1, id, 2) as varchar(5))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(coalesce(?, id) as varchar(10))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(coalesce(?, id) as varchar(10))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(coalesce(v, ?) as varchar(30))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(coalesce(v, ?) as varchar(30))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(nullif(id, ?) as varchar(10))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(nullif(id, ?) as varchar(10))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(decode(?, 1, ''x'', ''y'') as varchar(5))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(decode(?, 1, ''x'', ''y'') as varchar(5))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(decode(id, ?, ''x'', ''y'') as varchar(5))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(decode(id, ?, ''x'', ''y'') as varchar(5))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(decode(id, 1, ?, v) as varchar(30))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(decode(id, 1, ?, v) as varchar(30))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(substring(v from ? for ?) as varchar(10))') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(substring(v from ? for ?) as varchar(10))') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(trim(? from v) as varchar(10))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(trim(? from v) as varchar(10))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(upper(v) || ? as varchar(30))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(upper(v) || ? as varchar(30))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(dateadd(? day to dt) as varchar(30))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(dateadd(? day to dt) as varchar(30))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(dt + ? as date)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(dt + ? as date)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(n * ? as integer)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(n * ? as integer)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(abs(?) as integer)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(abs(?) as integer)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(char_length(?) as varchar(10))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(char_length(?) as varchar(10))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(cast(? as integer) as varchar(10))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(cast(? as integer) as varchar(10))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(case when 1 = 1 then cast(? as integer) else ? end as varchar(10))') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(case when 1 = 1 then cast(? as integer) else ? end as varchar(10))') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast((select first 1 id from t where id = ?) as varchar(10))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast((select first 1 id from t where id = ?) as varchar(10))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(? as varchar(10) character set utf8)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(? as varchar(10) character set utf8)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(? as blob sub_type text)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(? as blob sub_type text)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(? as boolean)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(? as boolean)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(? as timestamp with time zone)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(? as timestamp with time zone)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(? as decfloat(16))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(? as decfloat(16))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(? as int128)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(? as int128)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(? as char(3))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(? as char(3))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(ts at time zone ? as varchar(40))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(ts at time zone ? as varchar(40))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(? as date format ''YYYY-MM-DD'')') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select max(id) from t group by cast(? as date format ''YYYY-MM-DD'')') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(? as integer)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(? as integer)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(? as varchar(10))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(? as varchar(10))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(? as numeric(10,2))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(? as numeric(10,2))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(? as date)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(? as date)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(? as dnn)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(? as dnn)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(? as dv)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(? as dv)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(? as type of column t.n)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(? as type of column t.n)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(id + ? as varchar(10))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(id + ? as varchar(10))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(v || ? as varchar(30))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(v || ? as varchar(30))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(? || v as varchar(30))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(? || v as varchar(30))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(case when id = ? then ''a'' else ''b'' end as varchar(5))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(case when id = ? then ''a'' else ''b'' end as varchar(5))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(case when 1 = 1 then ? else v end as varchar(30))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(case when 1 = 1 then ? else v end as varchar(30))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(case when 1 = 1 then v else ? end as integer)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(case when 1 = 1 then v else ? end as integer)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(case when 1 = 1 then ? else 1 end as varchar(5))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(case when 1 = 1 then ? else 1 end as varchar(5))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(iif(id = 1, ?, n) as integer)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(iif(id = 1, ?, n) as integer)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(iif(? = 1, id, 2) as varchar(5))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(iif(? = 1, id, 2) as varchar(5))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(coalesce(?, id) as varchar(10))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(coalesce(?, id) as varchar(10))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(coalesce(v, ?) as varchar(30))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(coalesce(v, ?) as varchar(30))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(nullif(id, ?) as varchar(10))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(nullif(id, ?) as varchar(10))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(decode(?, 1, ''x'', ''y'') as varchar(5))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(decode(?, 1, ''x'', ''y'') as varchar(5))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(decode(id, ?, ''x'', ''y'') as varchar(5))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(decode(id, ?, ''x'', ''y'') as varchar(5))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(decode(id, 1, ?, v) as varchar(30))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(decode(id, 1, ?, v) as varchar(30))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(substring(v from ? for ?) as varchar(10))') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(substring(v from ? for ?) as varchar(10))') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(trim(? from v) as varchar(10))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(trim(? from v) as varchar(10))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(upper(v) || ? as varchar(30))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(upper(v) || ? as varchar(30))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(dateadd(? day to dt) as varchar(30))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(dateadd(? day to dt) as varchar(30))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(dt + ? as date)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(dt + ? as date)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(n * ? as integer)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(n * ? as integer)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(abs(?) as integer)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(abs(?) as integer)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(char_length(?) as varchar(10))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(char_length(?) as varchar(10))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(cast(? as integer) as varchar(10))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(cast(? as integer) as varchar(10))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(case when 1 = 1 then cast(? as integer) else ? end as varchar(10))') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(case when 1 = 1 then cast(? as integer) else ? end as varchar(10))') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast((select first 1 id from t where id = ?) as varchar(10))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast((select first 1 id from t where id = ?) as varchar(10))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(? as varchar(10) character set utf8)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(? as varchar(10) character set utf8)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(? as blob sub_type text)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(? as blob sub_type text)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(? as boolean)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(? as boolean)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(? as timestamp with time zone)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(? as timestamp with time zone)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(? as decfloat(16))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(? as decfloat(16))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(? as int128)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(? as int128)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(? as char(3))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(? as char(3))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(ts at time zone ? as varchar(40))') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(ts at time zone ? as varchar(40))') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(? as date format ''YYYY-MM-DD'')') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select count(*) from t having count(*) = cast(? as date format ''YYYY-MM-DD'')') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(? as integer) from rdb$database) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(? as integer) from rdb$database) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(? as varchar(10)) from rdb$database) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(? as varchar(10)) from rdb$database) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(? as numeric(10,2)) from rdb$database) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(? as numeric(10,2)) from rdb$database) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(? as date) from rdb$database) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(? as date) from rdb$database) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(? as dnn) from rdb$database) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(? as dnn) from rdb$database) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(? as dv) from rdb$database) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(? as dv) from rdb$database) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(? as type of column t.n) from rdb$database) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(? as type of column t.n) from rdb$database) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(id + ? as varchar(10)) from rdb$database) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(id + ? as varchar(10)) from rdb$database) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(v || ? as varchar(30)) from rdb$database) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(v || ? as varchar(30)) from rdb$database) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(? || v as varchar(30)) from rdb$database) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(? || v as varchar(30)) from rdb$database) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(case when id = ? then ''a'' else ''b'' end as varchar(5)) from rdb$database) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(case when id = ? then ''a'' else ''b'' end as varchar(5)) from rdb$database) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(case when 1 = 1 then ? else v end as varchar(30)) from rdb$database) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(case when 1 = 1 then ? else v end as varchar(30)) from rdb$database) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(case when 1 = 1 then v else ? end as integer) from rdb$database) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(case when 1 = 1 then v else ? end as integer) from rdb$database) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(case when 1 = 1 then ? else 1 end as varchar(5)) from rdb$database) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(case when 1 = 1 then ? else 1 end as varchar(5)) from rdb$database) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(iif(id = 1, ?, n) as integer) from rdb$database) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(iif(id = 1, ?, n) as integer) from rdb$database) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(iif(? = 1, id, 2) as varchar(5)) from rdb$database) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(iif(? = 1, id, 2) as varchar(5)) from rdb$database) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(coalesce(?, id) as varchar(10)) from rdb$database) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(coalesce(?, id) as varchar(10)) from rdb$database) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(coalesce(v, ?) as varchar(30)) from rdb$database) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(coalesce(v, ?) as varchar(30)) from rdb$database) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(nullif(id, ?) as varchar(10)) from rdb$database) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(nullif(id, ?) as varchar(10)) from rdb$database) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(decode(?, 1, ''x'', ''y'') as varchar(5)) from rdb$database) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(decode(?, 1, ''x'', ''y'') as varchar(5)) from rdb$database) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(decode(id, ?, ''x'', ''y'') as varchar(5)) from rdb$database) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(decode(id, ?, ''x'', ''y'') as varchar(5)) from rdb$database) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(decode(id, 1, ?, v) as varchar(30)) from rdb$database) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(decode(id, 1, ?, v) as varchar(30)) from rdb$database) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(substring(v from ? for ?) as varchar(10)) from rdb$database) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(substring(v from ? for ?) as varchar(10)) from rdb$database) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(trim(? from v) as varchar(10)) from rdb$database) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(trim(? from v) as varchar(10)) from rdb$database) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(upper(v) || ? as varchar(30)) from rdb$database) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(upper(v) || ? as varchar(30)) from rdb$database) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(dateadd(? day to dt) as varchar(30)) from rdb$database) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(dateadd(? day to dt) as varchar(30)) from rdb$database) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(dt + ? as date) from rdb$database) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(dt + ? as date) from rdb$database) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(n * ? as integer) from rdb$database) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(n * ? as integer) from rdb$database) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(abs(?) as integer) from rdb$database) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(abs(?) as integer) from rdb$database) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(char_length(?) as varchar(10)) from rdb$database) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(char_length(?) as varchar(10)) from rdb$database) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(cast(? as integer) as varchar(10)) from rdb$database) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(cast(? as integer) as varchar(10)) from rdb$database) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(case when 1 = 1 then cast(? as integer) else ? end as varchar(10)) from rdb$database) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(case when 1 = 1 then cast(? as integer) else ? end as varchar(10)) from rdb$database) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast((select first 1 id from t where id = ?) as varchar(10)) from rdb$database) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast((select first 1 id from t where id = ?) as varchar(10)) from rdb$database) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(? as varchar(10) character set utf8) from rdb$database) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(? as varchar(10) character set utf8) from rdb$database) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(? as blob sub_type text) from rdb$database) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(? as blob sub_type text) from rdb$database) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(? as boolean) from rdb$database) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(? as boolean) from rdb$database) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(? as timestamp with time zone) from rdb$database) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(? as timestamp with time zone) from rdb$database) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(? as decfloat(16)) from rdb$database) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(? as decfloat(16)) from rdb$database) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(? as int128) from rdb$database) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(? as int128) from rdb$database) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(? as char(3)) from rdb$database) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(? as char(3)) from rdb$database) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(ts at time zone ? as varchar(40)) from rdb$database) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(ts at time zone ? as varchar(40)) from rdb$database) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(? as date format ''YYYY-MM-DD'') from rdb$database) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select (select cast(? as date format ''YYYY-MM-DD'') from rdb$database) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(? as integer) as x from t)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(? as integer) as x from t)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(? as varchar(10)) as x from t)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(? as varchar(10)) as x from t)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(? as numeric(10,2)) as x from t)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(? as numeric(10,2)) as x from t)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(? as date) as x from t)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(? as date) as x from t)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(? as dnn) as x from t)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(? as dnn) as x from t)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(? as dv) as x from t)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(? as dv) as x from t)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(? as type of column t.n) as x from t)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(? as type of column t.n) as x from t)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(id + ? as varchar(10)) as x from t)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(id + ? as varchar(10)) as x from t)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(v || ? as varchar(30)) as x from t)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(v || ? as varchar(30)) as x from t)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(? || v as varchar(30)) as x from t)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(? || v as varchar(30)) as x from t)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(case when id = ? then ''a'' else ''b'' end as varchar(5)) as x from t)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(case when id = ? then ''a'' else ''b'' end as varchar(5)) as x from t)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(case when 1 = 1 then ? else v end as varchar(30)) as x from t)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(case when 1 = 1 then ? else v end as varchar(30)) as x from t)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(case when 1 = 1 then v else ? end as integer) as x from t)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(case when 1 = 1 then v else ? end as integer) as x from t)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(case when 1 = 1 then ? else 1 end as varchar(5)) as x from t)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(case when 1 = 1 then ? else 1 end as varchar(5)) as x from t)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(iif(id = 1, ?, n) as integer) as x from t)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(iif(id = 1, ?, n) as integer) as x from t)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(iif(? = 1, id, 2) as varchar(5)) as x from t)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(iif(? = 1, id, 2) as varchar(5)) as x from t)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(coalesce(?, id) as varchar(10)) as x from t)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(coalesce(?, id) as varchar(10)) as x from t)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(coalesce(v, ?) as varchar(30)) as x from t)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(coalesce(v, ?) as varchar(30)) as x from t)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(nullif(id, ?) as varchar(10)) as x from t)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(nullif(id, ?) as varchar(10)) as x from t)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(decode(?, 1, ''x'', ''y'') as varchar(5)) as x from t)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(decode(?, 1, ''x'', ''y'') as varchar(5)) as x from t)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(decode(id, ?, ''x'', ''y'') as varchar(5)) as x from t)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(decode(id, ?, ''x'', ''y'') as varchar(5)) as x from t)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(decode(id, 1, ?, v) as varchar(30)) as x from t)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(decode(id, 1, ?, v) as varchar(30)) as x from t)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(substring(v from ? for ?) as varchar(10)) as x from t)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(substring(v from ? for ?) as varchar(10)) as x from t)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(trim(? from v) as varchar(10)) as x from t)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(trim(? from v) as varchar(10)) as x from t)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(upper(v) || ? as varchar(30)) as x from t)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(upper(v) || ? as varchar(30)) as x from t)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(dateadd(? day to dt) as varchar(30)) as x from t)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(dateadd(? day to dt) as varchar(30)) as x from t)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(dt + ? as date) as x from t)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(dt + ? as date) as x from t)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(n * ? as integer) as x from t)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(n * ? as integer) as x from t)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(abs(?) as integer) as x from t)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(abs(?) as integer) as x from t)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(char_length(?) as varchar(10)) as x from t)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(char_length(?) as varchar(10)) as x from t)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(cast(? as integer) as varchar(10)) as x from t)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(cast(? as integer) as varchar(10)) as x from t)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(case when 1 = 1 then cast(? as integer) else ? end as varchar(10)) as x from t)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(case when 1 = 1 then cast(? as integer) else ? end as varchar(10)) as x from t)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast((select first 1 id from t where id = ?) as varchar(10)) as x from t)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast((select first 1 id from t where id = ?) as varchar(10)) as x from t)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(? as varchar(10) character set utf8) as x from t)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(? as varchar(10) character set utf8) as x from t)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(? as blob sub_type text) as x from t)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(? as blob sub_type text) as x from t)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(? as boolean) as x from t)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(? as boolean) as x from t)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(? as timestamp with time zone) as x from t)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(? as timestamp with time zone) as x from t)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(? as decfloat(16)) as x from t)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(? as decfloat(16)) as x from t)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(? as int128) as x from t)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(? as int128) as x from t)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(? as char(3)) as x from t)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(? as char(3)) as x from t)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(ts at time zone ? as varchar(40)) as x from t)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(ts at time zone ? as varchar(40)) as x from t)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(? as date format ''YYYY-MM-DD'') as x from t)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select x from (select cast(? as date format ''YYYY-MM-DD'') as x from t)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(? as integer) is not null)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(? as integer) is not null)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(? as varchar(10)) is not null)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(? as varchar(10)) is not null)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(? as numeric(10,2)) is not null)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(? as numeric(10,2)) is not null)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(? as date) is not null)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(? as date) is not null)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(? as dnn) is not null)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(? as dnn) is not null)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(? as dv) is not null)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(? as dv) is not null)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(? as type of column t.n) is not null)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(? as type of column t.n) is not null)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(id + ? as varchar(10)) is not null)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(id + ? as varchar(10)) is not null)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(v || ? as varchar(30)) is not null)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(v || ? as varchar(30)) is not null)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(? || v as varchar(30)) is not null)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(? || v as varchar(30)) is not null)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(case when id = ? then ''a'' else ''b'' end as varchar(5)) is not null)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(case when id = ? then ''a'' else ''b'' end as varchar(5)) is not null)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(case when 1 = 1 then ? else v end as varchar(30)) is not null)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(case when 1 = 1 then ? else v end as varchar(30)) is not null)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(case when 1 = 1 then v else ? end as integer) is not null)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(case when 1 = 1 then v else ? end as integer) is not null)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(case when 1 = 1 then ? else 1 end as varchar(5)) is not null)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(case when 1 = 1 then ? else 1 end as varchar(5)) is not null)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(iif(id = 1, ?, n) as integer) is not null)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(iif(id = 1, ?, n) as integer) is not null)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(iif(? = 1, id, 2) as varchar(5)) is not null)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(iif(? = 1, id, 2) as varchar(5)) is not null)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(coalesce(?, id) as varchar(10)) is not null)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(coalesce(?, id) as varchar(10)) is not null)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(coalesce(v, ?) as varchar(30)) is not null)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(coalesce(v, ?) as varchar(30)) is not null)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(nullif(id, ?) as varchar(10)) is not null)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(nullif(id, ?) as varchar(10)) is not null)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(decode(?, 1, ''x'', ''y'') as varchar(5)) is not null)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(decode(?, 1, ''x'', ''y'') as varchar(5)) is not null)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(decode(id, ?, ''x'', ''y'') as varchar(5)) is not null)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(decode(id, ?, ''x'', ''y'') as varchar(5)) is not null)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(decode(id, 1, ?, v) as varchar(30)) is not null)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(decode(id, 1, ?, v) as varchar(30)) is not null)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(substring(v from ? for ?) as varchar(10)) is not null)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(substring(v from ? for ?) as varchar(10)) is not null)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(trim(? from v) as varchar(10)) is not null)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(trim(? from v) as varchar(10)) is not null)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(upper(v) || ? as varchar(30)) is not null)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(upper(v) || ? as varchar(30)) is not null)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(dateadd(? day to dt) as varchar(30)) is not null)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(dateadd(? day to dt) as varchar(30)) is not null)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(dt + ? as date) is not null)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(dt + ? as date) is not null)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(n * ? as integer) is not null)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(n * ? as integer) is not null)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(abs(?) as integer) is not null)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(abs(?) as integer) is not null)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(char_length(?) as varchar(10)) is not null)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(char_length(?) as varchar(10)) is not null)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(cast(? as integer) as varchar(10)) is not null)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(cast(? as integer) as varchar(10)) is not null)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(case when 1 = 1 then cast(? as integer) else ? end as varchar(10)) is not null)') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(case when 1 = 1 then cast(? as integer) else ? end as varchar(10)) is not null)') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast((select first 1 id from t where id = ?) as varchar(10)) is not null)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast((select first 1 id from t where id = ?) as varchar(10)) is not null)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(? as varchar(10) character set utf8) is not null)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(? as varchar(10) character set utf8) is not null)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(? as blob sub_type text) is not null)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(? as blob sub_type text) is not null)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(? as boolean) is not null)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(? as boolean) is not null)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(? as timestamp with time zone) is not null)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(? as timestamp with time zone) is not null)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(? as decfloat(16)) is not null)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(? as decfloat(16)) is not null)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(? as int128) is not null)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(? as int128) is not null)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(? as char(3)) is not null)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(? as char(3)) is not null)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(ts at time zone ? as varchar(40)) is not null)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(ts at time zone ? as varchar(40)) is not null)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(? as date format ''YYYY-MM-DD'') is not null)') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select id from t where exists (select 1 from rdb$database where cast(? as date format ''YYYY-MM-DD'') is not null)') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(upper(?) as integer) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(upper(?) as integer) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then upper(?) else ? end as integer) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then upper(?) else ? end as integer) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then ? else ? end as varchar(10)) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then ? else ? end as varchar(10)) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then ? + ? else ? end as varchar(10)) from t') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then ? + ? else ? end as varchar(10)) from t') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then substring(? from ? for ?) else ? end as varchar(10)) from t') (1, 1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then substring(? from ? for ?) else ? end as varchar(10)) from t') ('1', '1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then trim(? from ?) else ? end as varchar(10)) from t') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then trim(? from ?) else ? end as varchar(10)) from t') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then ? at time zone ? else ? end as varchar(40)) from t') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then ? at time zone ? else ? end as varchar(40)) from t') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then -? else ? end as varchar(10)) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then -? else ? end as varchar(10)) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then ? || ? else ? end as integer) from t') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then ? || ? else ? end as integer) from t') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then upper(?) else ? end as date) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then upper(?) else ? end as date) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then gen_id(g, ?) else ? end as varchar(10)) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then gen_id(g, ?) else ? end as varchar(10)) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then extract(year from ?) else ? end as varchar(10)) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then extract(year from ?) else ? end as varchar(10)) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(decode(?, ?, ?, ?) as integer) from t') (1, 1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(decode(?, ?, ?, ?) as integer) from t') ('1', '1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(decode(?, 1, ?, ?) as varchar(10)) from t') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(decode(?, 1, ?, ?) as varchar(10)) from t') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(list(?, ?) as varchar(10)) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(list(?, ?) as varchar(10)) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then list(?) else ? end as varchar(10)) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then list(?) else ? end as varchar(10)) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then ? else ? end as varchar(10) character set utf8 collate unicode_ci) from t where v = ''abc''') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then ? else ? end as varchar(10) character set utf8 collate unicode_ci) from t where v = ''abc''') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then ? else ? end as dnn) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then ? else ? end as dnn) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then ? else ? end as blob sub_type binary) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then ? else ? end as blob sub_type binary) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then ? else ? end as varchar(32765)) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then ? else ? end as varchar(32765)) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then ? else ? end as varchar(32765) character set utf8) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then ? else ? end as varchar(32765) character set utf8) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then ? else ? end as char(32767)) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then ? else ? end as char(32767)) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then ? else ? end as time with time zone) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then ? else ? end as time with time zone) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then ? else ? end as decfloat(34)) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then ? else ? end as decfloat(34)) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then ? else ? end as numeric(38,4)) from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then ? else ? end as numeric(38,4)) from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then ? else ? end as date format ''YYYY'') from t') (1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then ? else ? end as date format ''YYYY'') from t') ('1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then ? else ? end as varchar(10)) from rdb$database where ? = 1') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then ? else ? end as varchar(10)) from rdb$database where ? = 1') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then ? else null end as varchar(10)) from t') (1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when 1 = 1 then ? else null end as varchar(10)) from t') ('1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case ? when 1 then ? else ? end as varchar(10)) from t') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case ? when 1 then ? else ? end as varchar(10)) from t') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case ? when ? then ? else ? end as varchar(10)) from t') (1, 1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case ? when ? then ? else ? end as varchar(10)) from t') ('1', '1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when ? then ? else ? end as varchar(10)) from t') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(case when ? then ? else ? end as varchar(10)) from t') ('1', '1', '1') into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(iif(?, ?, ?) as integer) from t') (1, 1, 1) into r do suspend; end^
execute block returns (r varchar(200)) as begin for execute statement ('select cast(iif(?, ?, ?) as integer) from t') ('1', '1', '1') into r do suspend; end^
set term ;^
