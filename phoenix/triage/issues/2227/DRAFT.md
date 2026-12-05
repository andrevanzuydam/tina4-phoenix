I've tested this on master (6.0.0.2548) and it's fixed. A `RECREATE TABLE` that fails on the key size of its unique constraint fails again the second time with the same "key size too big" error, not "object INDEX is in use". The table can then be dropped normally.

Build: master `9ee1900666` (6.0.0.2548), embedded, macOS arm64. Script and output: [phoenix/triage/issues/2227](https://github.com/andrevanzuydam/tina4-phoenix/tree/triage/2227/phoenix/triage/issues/2227).

```
-RECREATE TABLE "PUBLIC"."TAB" failed
-key size too big for index "PUBLIC"."CU"
(the same again on the second RECREATE)
drop table tab; commit;  -- succeeds
There is no table TAB in this database
```

Checked with help from Claude (AI); I ran and reviewed the script and results.
