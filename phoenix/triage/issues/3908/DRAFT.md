I've tested this on master (6.0.0.2548) and it's fixed. `update fu set fubar = fubar + 2` on a row where `fubar` is NULL runs, leaves it NULL, and isql carries on, with no abort.

Build: master `9ee1900666` (6.0.0.2548), embedded, macOS arm64. Script and output: [phoenix/triage/issues/3908](https://github.com/andrevanzuydam/tina4-phoenix/tree/triage/3908/phoenix/triage/issues/3908).

```
F_3908                          <null>
```

I think this one can be closed.

Checked with help from Claude (AI); I ran and reviewed the script and results.
