# Reply to Vlad on #9280 - draft, not posted

Answers [hvlad on #9280](https://github.com/FirebirdSQL/firebird/issues/9280#issuecomment-7487007149) ("any user attachment with different settings and changes data will broke such index. Am I wrong?"), which he linked from [#9413](https://github.com/FirebirdSQL/firebird/pull/9413#issuecomment-7487050367).

Measured 2026-12-08 with `two-attachments.sql` in this folder, through `phoenix/qa/old-red.sh 4 5 master`: 4.0.7, 5.0.4 and master `427c899009` all give THROUGH_INDEX 1, NATURAL_SCAN 2. Default config, so `ParallelWorkers = 1`.

---

You're right. With no parallel workers at all, an attachment in another time zone stores a key the index owner's session won't find. One row from an attachment in UTC, one from an attachment at +02:00, the same instant, then a query from a UTC attachment:

```sql
set time zone 'UTC';
create table t (id integer, ts timestamp with time zone);
create index t_local on t computed by (cast(ts as timestamp));
commit;
insert into t values (1, timestamp '2026-01-01 12:00:00 UTC');
commit;

connect '<db>';
set time zone '+02:00';
insert into t values (2, timestamp '2026-01-01 12:00:00 UTC');
commit;

connect '<db>';
set time zone 'UTC';
select count(*) from t where cast(ts as timestamp) = timestamp '2026-01-01 12:00:00';
-- PLAN (T INDEX (T_LOCAL)): 1
select count(*) from t where cast(ts as timestamp) = timestamp '2026-01-01 12:00:00' plan (t natural);
-- PLAN (T NATURAL): 2
```

Same result on 4.0.7, 5.0.4 and master `427c899009`. So the real bug is that the index key depends on the session, and the parallel build is one more way to hit it, inside a single statement. If you'd rather fix it at the root - refusing session-dependent expressions in expression and partial indexes, or evaluating keys in fixed settings - #9413 isn't needed and I'll close it. If such indexes stay allowed, #9413 still keeps one `CREATE INDEX` consistent with itself. Your call, and I'm happy to open a separate issue for the wider bug.

Prepared with help from Claude (AI); I reviewed it and ran the tests.
