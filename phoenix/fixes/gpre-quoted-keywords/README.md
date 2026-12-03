# Tests for the gpre quoted-keywords fix

Brief: [../gpre-quoted-keywords.md](../gpre-quoted-keywords.md).

## Running them

Start the snapshot server (it holds the test database), then point the tests at a built Firebird tree:

```bash
phoenix/bench/scripts/fb6.sh start
phoenix/fixes/gpre-quoted-keywords/test.sh /Users/mac/projects/tina4-phoenix-master/gen/Release/firebird
```

Every case is a small embedded-SQL C program. It will be preprocessed with that tree's gpre, compiled with clang against that tree's client library, run against a fresh database, and its output compared with what it should print. The exit code is the number of failed cases.

`epp-baseline.sh` covers the other promise in the brief: the engine's own `.epp` files must come out of gpre exactly the same after the fix.

```bash
phoenix/fixes/gpre-quoted-keywords/epp-baseline.sh compare /Users/mac/projects/tina4-phoenix-master /Users/mac/projects/phoenix-baselines/gpre-quoted-keywords
```

The baseline was saved from the unpatched build on 2026-12-03 - 25 of the 28 `.epp` files; the other three aren't part of the macOS build.

## Where it stands

[red-2026-12-03.md](red-2026-12-03.md) - the unpatched build: **14 of the 18 "fails today" cases fail, all 6 controls pass.** The four that already pass (`"DATE"` and `"ORDER"` columns, the `'DATABASE'` literal, a cursor named `"COUNT"`) stay in as proof the fix doesn't break them.
