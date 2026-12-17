
    set list on;
    -- the issue's statement and the duplicate's
    create table t_1497 (id int, fromdate date default '');
    create domain d_4455 smallint default 'foo';
    -- the other places a default is defined
    create table t_range (s smallint default 99999);
    create table t_long (c varchar(3) default 'abcd');
    create table t_host (id int);
    alter table t_host add d date default 'x';
    alter table t_host add i int;
    alter table t_host alter i set default 'abc';
    create domain d_ok smallint;
    alter domain d_ok set default 'abc';
    create procedure p_bad (a date = 'yesterday-ish') as begin end;
    set term ^;
    create function f_bad (a boolean = 'maybe') returns int as begin return 1; end^
    set term ;^
    commit;

    -- valid defaults are still accepted and used
    create table t_good (
        id int,
        d date default 'today',
        ts timestamp default 'now',
        s smallint default -32768,
        n numeric(5,2) default 1.234,
        third numeric(9,2) default 0.333333333333333333333,
        b boolean default 'true',
        u varchar(63) default user,
        bl blob sub_type text default 'any text'
    );
    create domain d_widen smallint;
    alter domain d_widen set default 99999 type int;
    commit;

    -- ALTER TABLE checks a default against the column's type after the whole statement
    create table t_alter (id int, c varchar(1) character set ascii, e varchar(1) character set ascii);
    commit;
    alter table t_alter alter c set default 'xx', alter c type varchar(2) character set ascii;
    alter table t_alter alter e set default 'xxx', alter e type varchar(2) character set ascii;
    commit;
    insert into t_good (id) values (1);
    select s, n, third, b, cast(bl as varchar(10)) as bl, iif(d = current_date, 'ok', 'bad') as d_today from t_good;
    insert into t_alter (id) values (1);
    select c from t_alter;

