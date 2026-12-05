I've tested this on 6.0.0.2535 and it is still an issue. A trigger on TEST1 inserts into TEST2 without a column list; `ALTER TABLE TEST2 ADD TESTFIELD VARCHAR(20) NOT NULL` is accepted while TEST2 is empty, and the next insert into TEST1 then fails inside the trigger.

Build: snapshot `d361290` (6.0.0.2535), SuperServer, macOS arm64.

```
validation error for column "PUBLIC"."TEST2"."TESTFIELD", value "*** null ***"
-At trigger "PUBLIC"."TEST1_BI" line: 3, col: 3
```

With rows already in TEST2, the `ALTER` is refused for the existing NULLs instead, so the dependency itself isn't what stops it.

Checked with help from Claude (AI); I ran and reviewed the script and results.
