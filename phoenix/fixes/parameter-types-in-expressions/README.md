# Tests for the parameter-types fix

Brief: [../parameter-types-in-expressions.md](../parameter-types-in-expressions.md).

## Running them

No server needed - the script opens its databases with the embedded engine of the Firebird tree you point it at:

```bash
uv run --project phoenix/bench python phoenix/fixes/parameter-types-in-expressions/test.py /Users/mac/projects/tina4-phoenix-master/gen/Release/firebird
```

Every case prepares one statement, reads the type the engine gives each `?`, and where it says so executes it with values and checks the first row. A dialect 3 database and a dialect 1 database are created fresh in a temporary folder each run. The exit code is the number of failed cases.

- **Fails today, passes after** - the three issues, plus the edges the change could break: other numeric types (`BIGINT`, `INT128`, `DECFLOAT`, `DOUBLE PRECISION`, `NUMERIC`), a parameter on either side, nested arithmetic, a `?` whose type must survive an outer sibling, `CAST` through `CASE`, `IIF` and `COALESCE`, and the statements that still can't be typed, which must all say "Data type unknown".
- **Must not change** - statements that work today because a type is handed down from outside (`SET`, `WHERE … > 5`), #2251, and today's typing of `CASE` and `COALESCE` without a `CAST` around them. Dialect 1 is checked separately: its arithmetic must behave exactly as before, while the `CAST` and `COALESCE` fixes apply there too, because neither has dialect rules of its own.

Some controls compare against `recorded.txt`, saved from the unpatched build with `--record`. `d1-6432` was added after the build was patched, so its value was read from the unpatched 6.0 snapshot engine (`d361290`) instead. Never re-record on a patched build - that would turn a regression into the new expectation.

## Where it stands

- [red-2026-12-04.md](red-2026-12-04.md) - the unpatched build: **all 23 "fails today" cases fail, all 16 controls pass.** `6432-coalesce` prepares as `CHAR(0)` and then fails on the value: "expected length 0, actual 3".
- [green-2026-12-04.md](green-2026-12-04.md) - `fix/parameter-types-in-expressions` (`c5cb00f3d9`): **42 of 42 pass, unit tests green.** The first patched run failed 3 controls: dialect 1 picked up the `CAST` and `COALESCE` fixes (kept, see above), and `WHERE n * ? > 5` changed its parameter from `INTEGER` to `NUMERIC(10,2)` - fixed, see the brief.

## 2026-12-09 - release gate

The cases grew to 76 through three review rounds (r1 and r2 answered test-first; all "recorded" controls re-recorded from master `fbf44296b7`, never from a patched build). Master 45 pass / 31 fail, `bc1b393b69` 76/76. Review r3 still found wrong results for statements outside these cases, so the gate is blocked: [GATE-2026-12-09.md](GATE-2026-12-09.md).
