-- #1064 DROP TABLE CASCADE
-- Is DROP TABLE ... CASCADE accepted on 6.0? And does DROP SCHEMA ... CASCADE
-- (new in 6.0) cover the "nuke part of a dev database" use case?
set autoterm on;

create schema dev;
create table dev.master (id integer primary key);
create table dev.detail (id integer, master_id integer references dev.master);
create view dev.v_master as select id from dev.master;
create trigger dev.master_bi for dev.master before insert as begin end;

drop table dev.master cascade;

drop schema dev cascade;
select count(*) as objects_left_in_dev from system.rdb$relations where rdb$schema_name = 'DEV';
