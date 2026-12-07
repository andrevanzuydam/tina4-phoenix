CREATE TABLE TABLE1 (
    ID     INTEGER,
    COMP1  COMPUTED BY (cast('' as varchar(25000))),
    COMP2  COMPUTED BY (cast('' as varchar(25000))),
    COMP3  COMPUTED BY (cast('' as varchar(25000)))
);
insert into table1 (id) values (1);
commit;
set list on;
select id, char_length(comp3) c3 from table1;
