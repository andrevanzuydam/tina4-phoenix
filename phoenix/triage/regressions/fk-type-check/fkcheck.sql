-- FK column type must match the referenced key: INTEGER referencing VARCHAR should be refused.
set autoddl off;
create table m1 (id varchar(10) primary key);
create table d1 (id integer references m1(id));
commit;
set list on;
select trim(rdb$relation_name) as fk_created_on from rdb$relation_constraints where rdb$constraint_type = 'FOREIGN KEY' order by 1;
