I've tested this on master (6.0.0.2548) and it's fixed. A table with eight computed columns, each a ten-branch `CASE` on the one before it, deeper than the report's, is created. Inserting a row and selecting the last column works, with no "request size limit exceeded".

Build: master `9ee1900666` (6.0.0.2548), embedded, macOS arm64. Script and output: [phoenix/triage/issues/3240](https://github.com/andrevanzuydam/tina4-phoenix/tree/triage/3240/phoenix/triage/issues/3240).

```
V_3240                          3
```

I think this one can be closed.

Checked with help from Claude (AI); I ran and reviewed the script and results.
