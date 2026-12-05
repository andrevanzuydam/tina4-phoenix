I've tested this on master (6.0.0.2548) and it's fixed. The query from the report runs without "Argument for ACOS must be in the range [-1, 1]" and returns 0. The argument works out to exactly 1 for that row, and `acos(1)` and `acos(-1)` give 0 and pi.

Build: master `9ee1900666` (6.0.0.2548), embedded, macOS arm64. Script and output: [phoenix/triage/issues/3352](https://github.com/andrevanzuydam/tina4-phoenix/tree/triage/3352/phoenix/triage/issues/3352).

```
D_3352                          0.000000000000000
A1                              0.000000000000000
AM1                             3.141592653589793
```

I think this one can be closed.

Checked with help from Claude (AI); I ran and reviewed the script and results.
