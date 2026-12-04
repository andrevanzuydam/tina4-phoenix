I've tested this on 6.0.0.2535 and it is still an issue. A table can have 255 formats: in a loop of `ALTER TABLE t ADD cN INTEGER; COMMIT;`, the 255th `ALTER` fails with "too many versions", and `RDB$FORMATS` holds formats 1 to 255 for the table.

Build: snapshot `d361290` (6.0.0.2535), SuperServer, macOS arm64.

```
unsuccessful metadata update
-TABLE "PUBLIC"."T"
-too many versions
```


Checked with help from Claude (AI); I ran and reviewed the script and results.
