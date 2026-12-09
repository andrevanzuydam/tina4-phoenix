# Pull request draft - NOT READY, do not post

> **Gate blocked, 2026-12-09.** Review r3 measured statements that work on master and return different values with this change (`coalesce(n + ?, ?)`, `? = n + ?`, `:p + n, round(:p, 3)`). The text below is the 2026-12-05 draft and no longer matches the branch: issue 6432 is out, `*` and `/` no longer take a type, constants give none. Rewrite after the redesign - see [GATE-2026-12-09.md](GATE-2026-12-09.md).

**Title:** Type parameters from their context in arithmetic, CAST and COALESCE (#547, #5748, #6432)
**From:** `andrevanzuydam/tina4-phoenix:fix/parameter-types-in-expressions` (`e18c594953`) **into** `FirebirdSQL/firebird:master`

---

Fixes #547, #5748, #6432.

A `?` gets its type from where it sits: the other side of a comparison, the target of an assignment, or a `CAST` around it. These three issues are the places where it gets none, or the wrong one: inside arithmetic (`select price * ? from items`), under a `CAST` with a `CASE` in between, and inside `COALESCE`. Each fix uses a pattern the compiler already has, and each is its own commit, so you can take some and leave others.

## Problem

| Statement | Today | Issue |
|---|---|---|
| `select id + ? from t` | Data type unknown | #547 |
| `select id * ? from t` | Invalid data type for multiplication in dialect 3 | #547 |
| `select dt + ? from t` | Adding two DATE values or two TIME values is not allowed | #547 |
| `select ? + ? from t` | Invalid data type for addition or subtraction in dialect 3 | #547 |
| `... where v = cast(case when 1 = 1 then ? else ? end as varchar(255))` | Data type unknown | #5748 |
| `... where coalesce(right(s, 3), '') = coalesce(?, '')` | the parameter is `CHAR(0)`, and any value fails with string right truncation | #6432 |

## Fix

- **One message for an untyped operand** (#547). In dialect 3, an arithmetic operand with no type yet leaves the result without one, so the statement says "Data type unknown" instead of an operator error.
- **Arithmetic takes a numeric sibling's type** (#547), the way comparisons type `? = FIELD`: `id + ?` asks for `INTEGER`, `n * ?` for the type of `n`. Only a bare `?` beside a number - `dt + ?` stays untyped. The type is provisional: it's written without `par_node`, so a type handed down later (`SET id = id + ?`, `WHERE n * ? > 5`) replaces it instead of being merged with it, and those statements keep the parameter types they have today. Dialect 1 is unchanged.
- **CAST hands its type through its source** (#5748) when the source has no type of its own yet - through `CASE`, `IIF` and `COALESCE`, but not into `? + 1`.
- **COALESCE takes a type from outside** (#6432), when it is the same kind as the one built from its items - text for text, number for number. The last commit adds that condition: without it, firebird-qa's `core_6108` (`'2019-' || COALESCE(?, 1) || '-01'` as a TIMESTAMP procedure argument) failed with "Datatypes are not comparable".

One choice to look at: `n * ?` with `n NUMERIC(10,2)` asks for `NUMERIC(10,2)`, so a rate like `1.075` is rounded to two places on the way in. Today that statement doesn't prepare at all; if you'd rather have a wider type for `*` and `/`, that's a change to the one helper.

## Testing

45 statements, prepared through the OO API, checking each parameter's type and executing with values ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/parameter-types-in-expressions)): on master 25 fail; with the change all 45 pass. They include controls that must not change - `SET` and `WHERE` targets, #2251's `CASE` into a blob, `core_6108`, a PSQL function and an `EXECUTE BLOCK` that keep their declared `NUMERIC(18,4)` and `INTEGER` parameters, and dialect 1 arithmetic.

firebird-qa, full suite, on macOS arm64 with the same build tree: master and this branch both have 77 failing tests out of 3,232, and the same ones apart from timing tests that pass or fail with run order. The unit tests pass. The fork's CI builds Linux, Windows, macOS x64 and Android green ([run](https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/47336830914)); GitHub had no macOS arm64 runner for that job, so that platform was built and tested locally.

I'm happy to turn the 45 statements into firebird-qa tests (`gh_547`, `gh_5748`, `gh_6432`).

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
