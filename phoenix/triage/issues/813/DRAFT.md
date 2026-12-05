I've tested this on 6.0.0.2535 and can't reproduce it. After `ALTER DOMAIN dom_test TYPE VARCHAR(3)`, inserting `'abc'` works and the `SELECT` returns all three rows.

Build: snapshot `d361290` (6.0.0.2535), SuperServer, macOS arm64.

```
     F1 F2
      1 ab
      2 ab
      3 abc
```

Checked with help from Claude (AI); I ran and reviewed the script and results.
