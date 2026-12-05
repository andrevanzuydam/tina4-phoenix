I've tested this on master (6.0.0.2548) and it's fixed. With `field1 VARCHAR(10)`, parameters longer than the column give answers instead of a string truncation error: `LIKE` with a 16-character pattern, `SIMILAR TO`, `STARTING WITH`, `CONTAINING` and `=`.

Build: master `9ee1900666` (6.0.0.2548), embedded, macOS arm64. Script and output: [phoenix/triage/issues/1361](https://github.com/andrevanzuydam/tina4-phoenix/tree/triage/1361/phoenix/triage/issues/1361).

```
field1 like ? '%abc%xxxxxxxxxxx' -> 0
field1 like ? '%abc%' -> 1
field1 similar to ? '%(abc|defghijklmnop)%' -> 1
field1 starting with ? 'abcdefghijklmnop' -> 0
field1 containing ? 'abcdefghijklmnop' -> 0
field1 = ? 'abcdefghijklmnop' -> 0
```

I think this one can be closed.

Checked with help from Claude (AI); I ran and reviewed the script and results.
