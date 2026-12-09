# Tests for the gpre quoted-keywords fix

Brief: [../gpre-quoted-keywords.md](../gpre-quoted-keywords.md).

## Running them

Run `test.sh` with a built Firebird tree and every case will be written as a small embedded SQL C program, preprocessed with that tree's gpre, compiled against its client library and run against a fresh database:

```bash
phoenix/fixes/gpre-quoted-keywords/test.sh /Users/mac/projects/phoenix-engines/g791-m            # on the snapshot server, localhost/3056
phoenix/fixes/gpre-quoted-keywords/test.sh /Users/mac/projects/phoenix-engines/g791-fix embedded # no server
```

The exit code is the number of failed cases. `KEEP=<dir>` keeps every `.epp` and generated `.c`, so two builds can be diffed; `CC=` picks the compiler. The last section, "Not fixed here", reports cases outside this fix without failing.

Run `epp-sweep.sh` against two builds and each will preprocess all 28 `.epp` files in the tree with `gpre` and `gpre_boot`, with the build's flags and again with `-sql_dialect 3`; then `diff -r` the two output folders:

```bash
phoenix/fixes/gpre-quoted-keywords/epp-sweep.sh <source-tree> <firebird-root> <build>/gen <out-dir>
```

`epp-baseline.sh` is the older check (hashes of a clean build's generated sources); the sweep replaces it, because it needs no clean rebuild and also covers dialect 3.

## Where it stands

- 2026-12-09 release gate: [GATE-2026-12-09.md](GATE-2026-12-09.md) - six independent review rounds (last verdict "merge"), red/green on the reporter's path ([red](red-2026-12-09.md), [green](green-2026-12-09.md)), the `.epp` sweep, a Linux debug build, a firebird-qa test.
- 2026-12-03: the first fix, [red](red-2026-12-03.md) and [green](green-2026-12-03.md) - superseded.
