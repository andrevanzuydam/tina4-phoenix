I've tested this on 6.0.0.2535 and can't reproduce it. With 500,000 rows and the table and update from the report, after `ALTER TABLE ... ADD` of the three columns, the update takes about the same time each time it runs.

Build: snapshot `d361290` (6.0.0.2535), SuperServer, macOS arm64.

```
update 1:   2.41 s
update 2:   2.57 s
update 3:   2.64 s
```

Rechecked on master `9ee1900666` (6.0.0.2548), SuperServer, macOS arm64, on 2026-12-05: same result.

Checked with help from Claude (AI); I ran and reviewed the script and results.
