I've tested this on master (6.0.0.2548) and it's fixed. With `set autoddl off`, altering `test2_view` and then `test_view` in one transaction commits. Both views have their new definitions afterwards.

Build: master `9ee1900666` (6.0.0.2548), embedded, macOS arm64. Script and output: [phoenix/triage/issues/3440](https://github.com/andrevanzuydam/tina4-phoenix/tree/triage/3440/phoenix/triage/issues/3440).

```
V                               TEST2_VIEW
SRC                             select cast(null as integer) from rdb$database
V                               TEST_VIEW
SRC                             select cast(null as integer) from rdb$database
```

I think this one can be closed.

Checked with help from Claude (AI); I ran and reviewed the script and results.
