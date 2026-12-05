I've tested this on master (6.0.0.2548) and it's fixed. `select * from y as x`, with X also the name of the first CTE, returns 1 instead of "CTE 'X' has cyclic dependencies".

Build: master `9ee1900666` (6.0.0.2548), embedded, macOS arm64. Script and output: [phoenix/triage/issues/5011](https://github.com/andrevanzuydam/tina4-phoenix/tree/triage/5011/phoenix/triage/issues/5011).

```
I                               1
```

I think this one can be closed.

Checked with help from Claude (AI); I ran and reviewed the script and results.
