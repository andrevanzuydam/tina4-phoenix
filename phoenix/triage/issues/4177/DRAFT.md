I've tested this on master (6.0.0.2548) and it's fixed. Recreating the global temporary table with a primary key and a foreign key to itself works, with no bugcheck, and both constraints are there afterwards.

Build: master `9ee1900666` (6.0.0.2548), embedded, macOS arm64. Script and output: [phoenix/triage/issues/4177](https://github.com/andrevanzuydam/tina4-phoenix/tree/triage/4177/phoenix/triage/issues/4177).

```
CNAME                           TTT$FK
CTYPE                           FOREIGN KEY
CNAME                           INTEG_2
CTYPE                           PRIMARY KEY
```

I think this one can be closed.

Checked with help from Claude (AI); I ran and reviewed the script and results.
