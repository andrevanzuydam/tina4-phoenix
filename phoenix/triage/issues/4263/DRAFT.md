I've tested this on master (6.0.0.2548) and it's fixed. On a `UNICODE_CI_AI` column holding 'C', `ci_ai_field collate unicode = 'c'` finds nothing and `= 'C'` finds the row, so it's case sensitive, the same as `LIKE`. Without the COLLATE the column's own case-insensitive collation still applies.

Build: master `9ee1900666` (6.0.0.2548), embedded, macOS arm64. Script and output: [phoenix/triage/issues/4263](https://github.com/andrevanzuydam/tina4-phoenix/tree/triage/4263/phoenix/triage/issues/4263).

```
EQ_UNICODE_LOWER_C              0
EQ_UNICODE_UPPER_C              1
LIKE_UNICODE_LOWER_C            0
EQ_CI_AI_LOWER_C                1
```

I think this one can be closed.

Checked with help from Claude (AI); I ran and reviewed the script and results.
