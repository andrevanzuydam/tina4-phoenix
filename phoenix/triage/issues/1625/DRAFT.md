I've tested this on master (6.0.0.2548) and can't reproduce it. The query from the report, with literals in place of the parameters and a couple of rows in each table, prepares and runs, returning both rows. There's no "context already in use" error.

Build: master `9ee1900666` (6.0.0.2548), embedded, macOS arm64. Script and output: [phoenix/triage/issues/1625](https://github.com/andrevanzuydam/tina4-phoenix/tree/triage/1625/phoenix/triage/issues/1625).

```
NAZEV  REGISTRACNIKATEGORIEID
a                           1
b                           2
```

Checked with help from Claude (AI); I ran and reviewed the script and results.
