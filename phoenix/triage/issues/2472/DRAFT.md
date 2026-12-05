I've tested this on master (6.0.0.2548) and it's fixed. `isql -x` now creates a computed column that reads another table as `COMPUTED BY (NULL)` in `CREATE TABLE`, and sets the real expression with `ALTER TABLE` after all the tables exist. The extracted script replays into a fresh database, and the column evaluates there.

Build: master `9ee1900666` (6.0.0.2548), embedded, macOS arm64. Script and output: [phoenix/triage/issues/2472](https://github.com/andrevanzuydam/tina4-phoenix/tree/triage/2472/phoenix/triage/issues/2472).

```
        TOTAL NUMERIC(38, 2) COMPUTED BY (NULL),
...
        ALTER TOTAL TYPE NUMERIC(38, 2) COMPUTED BY ((select coalesce(sum(price), 0) from order_items ...
```

I think this one can be closed.

Checked with help from Claude (AI); I ran and reviewed the script and results.
