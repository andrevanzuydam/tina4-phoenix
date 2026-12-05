I've tested this on master (6.0.0.2548) and it's fixed. `alter table mytable alter column mycolumn type varchar(50) character set iso8859_2` changes the column's character set from ISO8859_1 to ISO8859_2.

Build: master `9ee1900666` (6.0.0.2548), embedded, macOS arm64. Script and output: [phoenix/triage/issues/4538](https://github.com/andrevanzuydam/tina4-phoenix/tree/triage/4538/phoenix/triage/issues/4538).

```
CHARSET_NOW                     ISO8859_2
```

I think this one can be closed.

Checked with help from Claude (AI); I ran and reviewed the script and results.
