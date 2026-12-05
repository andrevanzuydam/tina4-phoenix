I've tested this on master (6.0.0.2548) and it's fixed. A table with an AFTER INSERT trigger that updates the same table, with a row inserted and committed, drops cleanly.

Build: master `9ee1900666` (6.0.0.2548), embedded, macOS arm64. Script and output: [phoenix/triage/issues/3647](https://github.com/andrevanzuydam/tina4-phoenix/tree/triage/3647/phoenix/triage/issues/3647).

```
drop table testit; commit;  -- succeeds
LEFT_3647                       0
```

I think this one can be closed.

Checked with help from Claude (AI); I ran and reviewed the script and results.
