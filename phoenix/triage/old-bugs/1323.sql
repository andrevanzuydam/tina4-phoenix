create exception error 'Error1'; create exception error2 'Error2'; commit;
set term ^;
create procedure same_exc returns (t varchar(20)) as begin
  exception error;
  when exception error do begin t = 'specific'; suspend; end
  when any do begin t = 'any'; suspend; end
end^
create procedure other_exc returns (t varchar(20)) as begin
  exception error2;
  when exception error do begin t = 'specific'; suspend; end
  when any do begin t = 'any'; suspend; end
end^
create procedure auton returns (t varchar(20)) as begin
  in autonomous transaction do begin
    exception error;
    when exception error do begin t = 'inner'; exception; end
  end
  when exception error do begin t = 'specific'; suspend; end
  when any do begin t = 'any'; suspend; end
end^
set term ;^
commit;
select 'same_exc' c, t from same_exc;
select 'other_exc' c, t from other_exc;
select 'auton' c, t from auton;
