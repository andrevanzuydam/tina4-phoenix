I've tested this on master `9ee1900666` (6.0.0.2548) and it is no longer an issue. In `update t set b = case when id in (1, 2) then ? else ? end`, with `b` a text blob, both parameters are described as `BLOB` and the statement prepares.

Build: master `9ee1900666` (6.0.0.2548), SuperServer, macOS arm64.

The check is `c-2251` in [phoenix/fixes/parameter-types-in-expressions/test.py](https://github.com/andrevanzuydam/tina4-phoenix/blob/phoenix/phoenix/fixes/parameter-types-in-expressions/test.py) on my fork:

```
PASS  c-2251               BLOB, BLOB
```

Checked with help from Claude (AI); I ran and reviewed the script and results.
