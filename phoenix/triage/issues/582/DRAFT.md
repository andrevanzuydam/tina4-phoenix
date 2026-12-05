I've tested this on 6.0.0.2535 and can't reproduce it. With `name VARCHAR(10)`, a 13-character parameter in `name = ?`, `LIKE ?` or `CONTAINING ?` no longer raises an error; it matches no rows, as it should.

Build: snapshot `d361290` (6.0.0.2535), SuperServer, macOS arm64.

```
name = ? with 'a_big_name'       (10 chars): 1 row(s)
name = ? with 'a_bigger_name'    (13 chars): 0 row(s)
name like ? with 'a_bigger_name%'   (14 chars): 0 row(s)
name containing ? with 'a_bigger_name'    (13 chars): 0 row(s)
```

Rechecked on master `9ee1900666` (6.0.0.2548), SuperServer, macOS arm64, on 2026-12-05: same result.

Checked with help from Claude (AI); I ran and reviewed the script and results.
