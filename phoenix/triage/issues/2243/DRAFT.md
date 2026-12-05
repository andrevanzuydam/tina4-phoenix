I've tested this on master (6.0.0.2548) and can't reproduce it. With an index on a `DOUBLE PRECISION` column, `-0e0` and `0e0` find the same row either way round, whether `0e0` or `-0e0` is stored. A range around zero finds it too, and a unique index refuses `-0e0` next to `0e0` as a duplicate.

Build: master `9ee1900666` (6.0.0.2548), embedded, macOS arm64. Script and output: [phoenix/triage/issues/2243](https://github.com/andrevanzuydam/tina4-phoenix/tree/triage/2243/phoenix/triage/issues/2243).

```
INDEX_EQ_MINUS_ZERO            1
MINUS_STORED_FOUND_BY_PLUS     1
MINUS_STORED_BELOW_ONE         1
violation of PRIMARY or UNIQUE KEY constraint "INTEG_1" on table "PUBLIC"."U"
```

Checked with help from Claude (AI); I ran and reviewed the script and results.
