I've tested this on master (6.0.0.2548) and it's fixed. The 17-segment unique key is still refused ("too many keys defined for index"), but the next `create table t2 (x int unique)` works as the first statement after it.

Build: master `9ee1900666` (6.0.0.2548), embedded, macOS arm64. Script and output: [phoenix/triage/issues/4249](https://github.com/andrevanzuydam/tina4-phoenix/tree/triage/4249/phoenix/triage/issues/4249).

```
Statement failed, SQLSTATE = 54011
unsuccessful metadata update
-RECREATE TABLE "PUBLIC"."T" failed
-too many keys defined for index "PUBLIC"."RDB$1"
TAB                             T2
```

I think this one can be closed.

Checked with help from Claude (AI); I ran and reviewed the script and results.
