# Why an expression index gives wrong answers when sessions differ

Issues: #9420 (closes), #9280 (closes - the parallel build is the same bug), #9355 (closes only with solution 1; its shape measured red on master), #9356 (same family, not measured)
Build tested: 6.0.0.2550 (master `427c899009`, embedded, macOS arm64), 4.0.7.3271 and 5.0.4.1812 (official Docker images)
Status: fix green, round 2 (review r1 rework: check moved to the compiled expression) - review r2, full firebird-qa and the six firebird-qa test updates running; Vlad asked on [#9280](https://github.com/FirebirdSQL/firebird/issues/9280#issuecomment-7511912794)
Branches: `fix/session-dependent-index-keys` (`09bab9a94a`, on upstream master `844f240552`), `phoenix/fixes/parallel-index-session-settings/wider/` (scripts), firebird-qa `fix/session-index-test` (`gh_9420_test.py`)
Source lines are upstream master `54936f761c`.

## The issue

When a row is stored, `IDX_store` will build an `IndexExpression` for each expression index (`src/jrd/btr.cpp:645`). Its request will be attached to the writer's own transaction (`btr.cpp:668`), so it runs with the writer's attachment. The caller's timestamp is copied in (`btr.cpp:673`), but nothing else is pinned. When `EVL_expr` then evaluates `cast(ts as timestamp)`, the conversion will ask `EngineCallbacks::getSessionTimeZone()` (`src/jrd/cvt.cpp:604`), which returns that attachment's `att_current_timezone` (`src/jrd/Attachment.h:601`). DECFLOAT casts and `ROUND` read `att_dec_status` the same way (`Attachment.h:638`). `IndexCondition` does the same for partial indexes (`btr.cpp:542-569`).

When a query arrives, `Retrieval::checkIndexExpression` (`src/jrd/optimizer/Retrieval.cpp:945`) will match the index by the shape of the expression alone (`sameAs`), and the search key will be compared with keys that other sessions computed in their own settings. A natural scan evaluates the same expression in the reader's settings. So the index and the table disagree:

- **#9420, measured:** a row stored at UTC and the same instant stored at +02:00; a UTC query finds 1 row through the index and 2 by natural scan. The same with DECFLOAT `round floor` against the default. 4.0.7, 5.0.4 and master.
- **#9280, measured earlier:** a parallel `CREATE INDEX` hands rows to `WorkerAttachment`s (`src/jrd/idx.cpp:572`) with default settings, so one statement builds a self-contradicting index.
- **#9355, measured on master (`current-date-partial.sql`):** a partial index `where due <= current_date`, a row stored at -10:00, a query at +14:00 (always a day later): through the index 0, natural 1. `CURRENT_DATE` follows the session's zone, and both it and `CURRENT_TIMESTAMP` (#9356) move with time, so even one session gets stale keys.
- Garbage collection and sweep run in their own attachments with default settings too, so they will compute a different key for a row stored in another time zone and may fail to remove its entry (theory, read in source, not measured).

## Why it's worth fixing

It's silent wrong results: the automatic plan picks the index and no error is raised. Anybody with users in more than one time zone and an expression index that converts a `WITH TIME ZONE` value can hit it, and so can every replica (the applier runs with default settings). It also settles #9413: the narrow parallel fix becomes unnecessary or a footnote.

## What users can write today (measured on master, `workarounds*.sql`)

- `cast(ts at time zone 'UTC' as timestamp)` still converts into the session's zone (14:00 at +02:00), so there's no cast that pins the zone.
- `extract(hour from ts)` and `datediff(second from timestamp '1970-01-01 00:00:00 UTC' to ts)` don't depend on the session: same result at UTC and +02:00.
- `round()` and `cast(... as integer)` on DECFLOAT both follow the session's rounding mode; `trunc()` doesn't (2 under `floor` and `ceiling`), so `cast(trunc(v) as integer)` is a rewrite users can make.

## Possible solutions

1. **Refuse such expressions at `CREATE INDEX` / `ALTER INDEX`.** Walk the expression and condition at DDL time and refuse anything that reads the session time zone, the DECFLOAT settings, the current date or time, or the session context (`CURRENT_USER`, `RDB$GET_CONTEXT`), like PostgreSQL's "functions in index expression must be marked IMMUTABLE". Closes #9420, #9280, #9355, #9356 for new indexes. Risks: existing DDL scripts that create such indexes will start to fail; indexes already in databases (and restored by gbak, which writes `RDB$INDICES` directly) stay wrong; and for DECFLOAT there's no independent rewrite to offer users yet.
2. **Compute keys in fixed settings, and use the index only when the reader's settings match.** Pin UTC and the default DECFLOAT status around `IndexExpression` / `IndexCondition` evaluation, so every writer, worker, GC and replica computes the same key; then let `Retrieval` skip a session-dependent index when the reader's settings differ, falling back to another plan. Closes #9420 and #9280; doesn't help #9355 / #9356 (time still moves). Risks: needs the same expression walk as solution 1, plus an optimizer rule; indexes built before the change hold mixed keys until rebuilt; and a session at +02:00 silently loses the index, which looks like a performance regression.
3. **Leave it and document it, keep #9413 for the parallel case.** No behaviour change; the wrong results stay.

We'd take **1 for new definitions**, because it's the only one that also closes #9355 / #9356 and it never returns wrong results quietly, with a clear error text naming the setting. But it changes what users can create, and that's a design call the developers have to make - it's why the direction is asked on #9280 before any code. Both 1 and 2 need the same first piece: a walk that says whether an expression depends on the session.

## How we plan to fix it

1. Andre reads this brief. Vlad answers on #9280 (solution 1, 2 or something else).
2. Tests red (below), on master `427c899009`.
3. The shared piece: `ExprNode::sessionDependent()` (or a visitor in `src/dsql/ExprNodes.cpp`) - true for `CURRENT_DATE/TIME/TIMESTAMP`, `LOCALTIME/LOCALTIMESTAMP`, `CURRENT_USER/ROLE/CONNECTION/TRANSACTION`, `RDB$GET_CONTEXT`, any `CastNode` or implicit conversion between a `WITH TIME ZONE` type and one without, and any DECFLOAT rounding or conversion to an exact type; non-deterministic functions and procedures count as dependent.
4. Solution 1: call it from `CreateIndexNode` / `AlterIndexNode` and raise a new error. Solution 2: pin the settings in `IndexExpression` / `IndexCondition` and skip in `Retrieval::checkIndexExpression` / the condition match.
5. Tests green, whole firebird-qa suite against master, fork CI on every platform, PR text to Andre.

## Tests we'll write first

- **Fails today, passes after:** `gh_9420_test.py` (written, red on master through firebird-qa). Its expected output is two equal counts for solution 2; for solution 1 it changes to the new error on `CREATE INDEX`.
- **For solution 1:** one `CREATE INDEX` per dependent construct above, each refused; #9355 / #9356 shapes refused.
- **Must not change (controls):** `upper(name)`, `extract(hour from ts)`, `datediff(... to ts)`, arithmetic on integers and NUMERIC, and every expression and partial index already in firebird-qa - the full suite shows which existing tests create a now-refused index.
- **Upstream:** `gh_9420_test.py` on firebird-qa `fix/session-index-test`, one PR when the fix goes up.

## Not known yet

- Whether #9356 (`CURRENT_TIMESTAMP`) still fails on master; #9355's shape does. Settle: the same script with a timestamp deadline.
- How many firebird-qa tests create an index that solution 1 would refuse. Settle: run the suite with the check in warning-only mode.
- Whether GC and sweep leave stale entries for rows written in another zone (theory from reading source). Settle: a script that deletes such a row, sweeps, and validates the index.
