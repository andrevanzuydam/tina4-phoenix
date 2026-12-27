-- Issue 5552: SHOW PROCEDURE with TYPE OF COLUMN parameters crashes isql.
-- Our log: Fixed - shows the procedure with its TYPE OF COLUMN parameters.
-- Expected now: SHOW PROCEDURE prints the source and ID / NAME as TYPE OF COLUMN PERSON.ID / PERSON.NAME; isql exits normally.
create or alter procedure sp_ins_person as begin end;
commit;
recreate table person (
  id integer,
  name varchar(40)
);
commit;
set term ^;
create or alter procedure sp_ins_person (
  id type of column person.id,
  name type of column person.name
) as
    declare variable new_id type of column person.id;
begin
  insert into person (id, name) values (:id, :name) returning id into :new_id;
end^
set term ;^
commit;
show procedure sp_ins_person;
select 'isql still alive' as status from rdb$database;
