-- #1036 New database object - Constants
-- Checks how far 6.0 package constants (PR #8916) cover the original request:
-- constants usable in PSQL, in DML, in a domain DEFAULT and in a domain CHECK.
set autoterm on;
set list on;

create package kinds as
begin
  constant k_min smallint = 1;
  constant k_max smallint = 3;
  constant min_year integer = 1950;
end;

-- 1. DML
select kinds.k_min, kinds.k_max, kinds.min_year from rdb$database;

-- 2. PSQL (trigger), the example from the 2008 comment
create table t (id integer, yr integer);
create trigger t_bi for t before insert as
begin
  if (new.yr < kinds.min_year) then new.yr = kinds.min_year;
end;
insert into t (id, yr) values (1, 1900);
select yr from t;

-- 3. Domain CHECK, the example from the original request
create domain ttypekind_chk as smallint check (value in (kinds.k_min, kinds.k_max));
create table t3 (k ttypekind_chk);
insert into t3 values (1);   -- allowed: equals k_min
insert into t3 values (3);   -- allowed: equals k_max
insert into t3 values (2);   -- must fail the check
select count(*) as rows_in_t3 from t3;

-- 4. Domain DEFAULT, the example from the original request
create domain ttypekind_def as smallint default kinds.k_min not null;

-- 5. Table column DEFAULT
create table t2 (k smallint default kinds.k_min);
