I've tested this on master (6.0.0.2548) and can't reproduce it. Following the report, I loaded every single code point from U+0020 to U+FFFD, leaving out the surrogates, into an indexed `VARCHAR(6) CHARACTER SET UTF8 COLLATE UNICODE` column. That's 63,454 rows. An equality search and an `ORDER BY` both go through the index without a consistency check. U+FDFA, which decomposes into 18 characters, also goes in once, twice and six times.

Build: master `9ee1900666` (6.0.0.2548), embedded, macOS arm64. Script and output: [phoenix/triage/issues/1916](https://github.com/andrevanzuydam/tina4-phoenix/tree/triage/1916/phoenix/triage/issues/1916).

```
CODE_POINTS_LOADED   63454
FOUND_BY_INDEX           1
PLAN ("PUBLIC"."SHEET" ORDER "PUBLIC"."SHEET_A")
ORDERED_BY_INDEX     63454
```

Checked with help from Claude (AI); I ran and reviewed the script and results.
