    recreate table t (
        n integer,
        n1 computed by (n),
        n2 computed by (n1)
    );

    recreate table t2 (
        n integer,
        c1 computed by (1),
        c2 computed by (c1)
    );

    alter table t alter n1 computed by (n2);
    commit;

    set autoddl off;
    alter table t2 drop c1;
    alter table t2 add c1 computed by (c2);
    commit;

    select * from t;
    select * from t2; -- THIS LEAD SERVER CRASH (checked on WI-T4.0.0.399)
