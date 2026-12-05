I've tested this on master (6.0.0.2548) and it's fixed, as the QA notes on this ticket say (fixed between December 2018 and January 2019). A database with a procedure and a trigger that name indices in explicit plans restores with `gbak -c -i`. gbak warns that the plans can't use the inactive indices, but the restore completes, and the procedure, the trigger and the inactive indices are all there.

Build: master `9ee1900666` (6.0.0.2548), embedded, macOS arm64. Script and output: [phoenix/triage/issues/2149](https://github.com/andrevanzuydam/tina4-phoenix/tree/triage/2149/phoenix/triage/issues/2149).

```
gbak: WARNING:there is no index "PUBLIC"."RDB$PRIMARY1" for table "PUBLIC"."T"
gbak: WARNING:    index "PUBLIC"."T_V" cannot be used in the specified plan
restore exit 0
PROCS 1, TRIGS 1, both indices RDB$INDEX_INACTIVE = 1
```

Checked with help from Claude (AI); I ran and reviewed the script and results.
