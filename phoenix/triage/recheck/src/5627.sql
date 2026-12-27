-- Issue 5627: the call stack shows the wrong line (20, the END) for a multiple-rows error at line 13 when an unexecuted FOR SELECT FIRST 5 is above.
-- Our log: Fixed - the error points at line 13, the SELECT, counted from CREATE.
-- Expected now: "multiple rows in singleton select" with "At procedure ... line: 13".
create database '/tmp/triage-5627.fdb' user sysdba;
set term ^;
create or alter procedure tmp_sp
returns (i integer )
as
  declare variable j integer;
begin
  if (1=2) then begin
    for select first 5 RDB$TYPE from RDB$TYPES into :j /* not executed, comment out `first 5` to get correct line number in call stack */
    do begin
      /* ... */
    end
  end
  else if (1=1) then begin
    Select RDB$TYPE from RDB$TYPES into :j; /* line 13, multiple rows exception happens here */
    /* ... */
    suspend;
  end else if (2=3) then begin
    /* ... */
    suspend;
  end
end /* line 20, call stack shows this line when `first 5` is used above */
^
set term ;^
commit;
select * from tmp_sp;
