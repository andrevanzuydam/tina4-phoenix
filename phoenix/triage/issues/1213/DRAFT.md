I've tested this on master (6.0.0.2548) and it's fixed. `where bin_and(2, 2 + 4) <> 0` no longer raises "Arguments for BIN_AND must be integral types", and the query returns its row.

Build: master `9ee1900666` (6.0.0.2548), embedded, macOS arm64. Script and output: [phoenix/triage/issues/1213](https://github.com/andrevanzuydam/tina4-phoenix/tree/triage/1213/phoenix/triage/issues/1213).

```
C_1213                          1
```

I think this one can be closed.

Checked with help from Claude (AI); I ran and reviewed the script and results.
