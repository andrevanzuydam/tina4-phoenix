# Issue - posted 2026-12-08 as [#9420](https://github.com/FirebirdSQL/firebird/issues/9420)

**Title:** Expression index keys depend on the session's time zone and DECFLOAT rounding

---

An expression index stores each key in the session settings of the attachment that wrote the row. When two attachments use a different time zone or DECFLOAT rounding, the same value gets two different keys, and a query through the index misses rows a natural scan returns. Vlad pointed this out on #9280, and it happens with `ParallelWorkers = 1`: the parallel build in #9280 is the same bug inside a single statement.

```sql
set time zone 'UTC';
create table t (id integer, ts timestamp with time zone);
create index t_local on t computed by (cast(ts as timestamp));
create table d (id integer, v decfloat(16));
create index d_int on d computed by (cast(v as integer));
commit;
insert into t values (1, timestamp '2026-01-01 12:00:00 UTC');
insert into d values (1, 2.5);
commit;

connect '<db>';
set time zone '+02:00';
set decfloat round floor;
insert into t values (2, timestamp '2026-01-01 12:00:00 UTC');
insert into d values (2, 2.5);
commit;

connect '<db>';
set time zone 'UTC';
select count(*) from t where cast(ts as timestamp) = timestamp '2026-01-01 12:00:00' plan (t index (t_local));  -- 1
select count(*) from t where cast(ts as timestamp) = timestamp '2026-01-01 12:00:00' plan (t natural);          -- 2
select count(*) from d where cast(v as integer) = 3 plan (d index (d_int));                                       -- 1
select count(*) from d where cast(v as integer) = 3 plan (d natural);                                             -- 2
```

| Build | Through the index | Natural scan |
|---|---|---|
| 4.0.7.3271 | 1 | 2 |
| 5.0.4.1812 | 1 | 2 |
| master `427c899009` (6.0.0.2550) | 1 | 2 |

Both the time zone and the DECFLOAT case give those counts on every build. The automatic plan picks the index, so ordinary queries return the wrong answer. It's the same family as #9355 and #9356 (partial indexes on `CURRENT_DATE` and `CURRENT_TIMESTAMP`), but here the expression is the same for everybody and only the session settings differ.

A firebird-qa test is written: [gh_session_index_test.py on my fork](https://github.com/andrevanzuydam/firebird-qa/blob/fix/session-index-test/tests/bugs/gh_session_index_test.py). It fails on master through firebird-qa (the same script fails on 4.0.7 and 5.0.4) and expects both plans to return 2. I'll rename it after this issue.

I'll send a PR to fix it. On #9280 I asked which direction you'd prefer: refusing session-dependent expressions in expression and partial indexes, or computing index keys in fixed settings rather than the session's. The test's expected output follows whichever you choose.

Prepared with help from Claude (AI); I reviewed it and ran the tests.
