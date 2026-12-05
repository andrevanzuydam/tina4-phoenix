I've tested this on master (6.0.0.2548) and it's fixed, as far as a script can show it. The report couldn't be reproduced at the time, so this follows its table: with `UNIQUE (F1, F2, F3)`, the second (1, 2, NULL) row is refused, the index and a natural scan both find the one row, and dropping and re-adding the constraint works.

Build: master `9ee1900666` (6.0.0.2548), embedded, macOS arm64. Script and output: [phoenix/triage/issues/4010](https://github.com/andrevanzuydam/tina4-phoenix/tree/triage/4010/phoenix/triage/issues/4010).

```
Statement failed, SQLSTATE = 23000
violation of PRIMARY or UNIQUE KEY constraint "UNQ1_TABLE1" on table "PUBLIC"."TABLE1"
-Problematic key value is ("F1" = 1, "F2" = 2, "F3" = NULL)
ROWS_INDEXED                    1
ROWS_NATURAL                    1
ROWS_AFTER_REBUILD              1
```

I think this one can be closed.

Checked with help from Claude (AI); I ran and reviewed the script and results.
