-- #1028 Short Parameter/Variable syntax for SPs
-- Is "declare variable i1, i2 integer" or "(p1, p2 integer)" accepted on 6.0?
set autoterm on;

create procedure p_short_vars as
  declare variable i1, i2 integer;
begin
end;

create procedure p_short_params (p1, p2 integer) as
begin
end;
