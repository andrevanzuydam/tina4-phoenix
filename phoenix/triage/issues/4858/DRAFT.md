I've tested this on master (6.0.0.2548) and it's fixed. The procedure with `update ... returning id, z, rdb$db_key` and no table alias compiles and runs: it returns the row's new Z and its 8-byte DB_KEY.

Build: master `9ee1900666` (6.0.0.2548), embedded, macOS arm64. Script and output: [phoenix/triage/issues/4858](https://github.com/andrevanzuydam/tina4-phoenix/tree/triage/4858/phoenix/triage/issues/4858).

```
ID                              1
NEW_Z                           15
DBKEY_LENGTH                    8
```

I think this one can be closed.

Checked with help from Claude (AI); I ran and reviewed the script and results.
