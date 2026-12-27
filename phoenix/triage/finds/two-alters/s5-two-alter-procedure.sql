-- Expected (written before running, 5.0 after COMMIT): EXECUTE PROCEDURE p(1, 2, 3) gives 6; master theory: the first ALTER's parameter list stays.
set autoddl off;
set term ^;
create procedure p(x integer) returns (r integer) as begin r = x; end^
commit^
alter procedure p(x integer, y integer) returns (r integer) as begin r = x + y; end^
alter procedure p(x integer, y integer, z integer) returns (r integer) as begin r = x + y + z; end^
commit^
execute procedure p(1, 2, 3)^
