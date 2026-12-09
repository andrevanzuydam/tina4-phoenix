create domain dnn integer not null;
commit;
set list on;
set term ^;
execute block returns (r varchar(60)) as begin
  execute statement ('select cast(iif(1 = 1, ?, ?) as dnn) from rdb$database') (null, 1) into r; suspend; end^
execute block returns (r varchar(60)) as begin
  execute statement ('select cast(? as dnn) from rdb$database') (null) into r; suspend; end^
set term ;^
