I've tested this on master (6.0.0.2548) and it's fixed. The unknown column inside the derived table is now reported where it is, at line 4, column 8, as the report asked. Unknown columns in a derived table's select list and in an `EXISTS` subquery point at the right place too.

Build: master `9ee1900666` (6.0.0.2548), embedded, macOS arm64. Script and output: [phoenix/triage/issues/2084](https://github.com/andrevanzuydam/tina4-phoenix/tree/triage/2084/phoenix/triage/issues/2084).

```
-Column unknown
-"ERR_IDENTIFIER"
-At line 4, column 8
```

Checked with help from Claude (AI); I ran and reviewed the script and results.
