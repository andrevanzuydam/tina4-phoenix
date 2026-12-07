
    alter character set utf8 set default collation unicode_ci_ai;
    commit;
    set list on;

    create table tab (
        ci_ai_field varchar(5) character set utf8 collate unicode_ci_ai
       ,u_field varchar(5) character set utf8 collate unicode
    );
    insert into tab values ('c', 'c');
    insert into tab values ('C', 'C');
    commit;

    -- The report: the explicit COLLATE UNICODE must win over the literal's default collation
    select count(*) eq_collate_unicode from tab where ci_ai_field collate unicode = 'c';
    select count(*) eq_collate_unicode_rev from tab where 'c' = ci_ai_field collate unicode;
    select count(*) like_collate_unicode from tab where ci_ai_field collate unicode like 'c';

    -- The same without any COLLATE: a column declared COLLATE UNICODE
    select count(*) eq_unicode from tab where u_field = 'c';
    select count(*) eq_unicode_rev from tab where 'c' = u_field;
    select count(*) neq_unicode from tab where u_field <> 'c';
    select count(*) not_distinct_unicode from tab where u_field is not distinct from 'c';
    select count(*) between_unicode from tab where u_field between 'c' and 'c';
    select count(*) in_unicode from tab where u_field in ('c', 'x');
    select count(*) case_unicode from tab where (case u_field when 'c' then 1 end) = 1;
    select count(*) starting_unicode_rev from tab where 'c' starting with u_field;

    -- Controls: these keep their case-insensitive collation
    select count(*) eq_ci_ai from tab where ci_ai_field = 'c';
    select count(*) eq_literal_collate_ci_ai from tab where u_field = 'c' collate unicode_ci_ai;

    -- With an index on the UNICODE column the answer must not change
    create index tab_u on tab(u_field);
    commit;
    set plan on;
    select count(*) eq_unicode_index from tab where u_field = 'c';
    select count(*) in_unicode_index from tab where u_field in ('c', 'x');

