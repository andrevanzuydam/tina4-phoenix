I've tested this on master (6.0.0.2548) and it's fixed. A table with three `COMPUTED BY (cast('' as varchar(25000)))` columns works with `select *`, with no "block size exceeds implementation restriction". Its backup restores, with no "new record size of 75014 bytes", and the restored table answers.

Build: master `9ee1900666` (6.0.0.2548), embedded, macOS arm64. Script and output: [phoenix/triage/issues/3540](https://github.com/andrevanzuydam/tina4-phoenix/tree/triage/3540/phoenix/triage/issues/3540).

```
select * from table1;          -- returns the row
restore exit 0
ID 1, C3 0                     -- from the restored database
```

I think this one can be closed.

Checked with help from Claude (AI); I ran and reviewed the script and results.
