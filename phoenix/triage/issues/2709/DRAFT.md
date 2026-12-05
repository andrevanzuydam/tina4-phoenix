I've tested this on master (6.0.0.2548) and can't reproduce it. With `set autoddl off`, the master table (`UNICODE_FSS` key) and the detail table (`WIN1251` foreign key) now commit without "partner index segment no 1 has incompatible data type". A second `COMMIT` and a `ROLLBACK` after it are harmless, and there's no bugcheck. Both tables and the foreign key are there.

Build: master `9ee1900666` (6.0.0.2548), embedded, macOS arm64. Script and output: [phoenix/triage/issues/2709](https://github.com/andrevanzuydam/tina4-phoenix/tree/triage/2709/phoenix/triage/issues/2709).

```
C                               INTEG_4
T                               FOREIGN KEY
R                               TEST_CS__DETAIL
```

I think this one can be closed.

Checked with help from Claude (AI); I ran and reviewed the script and results.
