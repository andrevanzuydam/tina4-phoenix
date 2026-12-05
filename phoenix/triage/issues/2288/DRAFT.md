I've tested this on master (6.0.0.2548) and it's fixed. `drop table ""` - and `drop view ""` and `drop procedure ""` - now stop in the parser with "Zero length identifiers are not allowed", the same message `create table ""` gives. There's no more "Table  does not exist" with an empty name.

Build: master `9ee1900666` (6.0.0.2548), embedded, macOS arm64. Script and output: [phoenix/triage/issues/2288](https://github.com/andrevanzuydam/tina4-phoenix/tree/triage/2288/phoenix/triage/issues/2288).

```
drop table "";
Statement failed, SQLSTATE = 42000
Dynamic SQL Error
-SQL error code = -104
-Zero length identifiers are not allowed
```

Checked with help from Claude (AI); I ran and reviewed the script and results.
