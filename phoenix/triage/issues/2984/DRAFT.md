I've tested this on master (6.0.0.2548) and it's fixed. Adding a foreign key to `MON$STATEMENTS` is now refused up front with a clear error, because monitoring tables live in the SYSTEM schema. There's no assert and no "persistent table cannot reference" message.

Build: master `9ee1900666` (6.0.0.2548), embedded, macOS arm64. Script and output: [phoenix/triage/issues/2984](https://github.com/andrevanzuydam/tina4-phoenix/tree/triage/2984/phoenix/triage/issues/2984).

```
Statement failed, SQLSTATE = 28000
ALTER TABLE "SYSTEM"."MON$STATEMENTS" failed
-Cannot CREATE/ALTER/DROP TABLE in SYSTEM schema
```

I think this one can be closed.

Checked with help from Claude (AI); I ran and reviewed the script and results.
