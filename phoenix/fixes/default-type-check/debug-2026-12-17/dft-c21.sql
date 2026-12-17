set list on;
create table c21 (id int, v varchar(5) default 1.5e0);
commit;
insert into c21 (id) values (1);
select v from c21;
create table c22 (id int, v varchar(20) default 1.5e0);
commit;
insert into c22 (id) values (1);
select v, char_length(v) from c22;
