# An expression index that reads its own table crashes the engine (#4107)

**Upstream check (2026-12-05).** No upstream PR mentions #4107 or #3616 (which #4107 is "replaced by"), and `upstream/master` is still `9ee1900666`.

**Problem.** `create index t_idx on t computed by ((select min(id) from t))` is accepted, and the next `insert into t` crashes the engine. On macOS it's a SIGSEGV; the report shows a consistency check. Measured on master `9ee1900666`: 6 of the 7 self-reading forms crash ([red](index-expression-self-read/red-2026-12-05.md)).
- With our #739 stack guard the crash becomes "stack size insufficient", but undoing the insert re-evaluates the expression too, so the transaction is invalidated, and isql then hung at exit. The guard doesn't make this usable; refusing the index does.

**Fix.** `CREATE INDEX ... COMPUTED BY` gets the compiled expression back from `defineComputed()` (a new optional out parameter). `readsRelation()` walks it, subqueries included, and also into `AggregateSourceNode` and `UnionSourceNode`, which keep their queries outside `getChildren()`. If the expression reads the indexed table, the index is refused with the existing "Cannot have circular dependencies with computed fields". An expression that reads *other* tables is still allowed, so #3616's wider ask (refuse all subqueries) is left to the maintainers. A key computed from the other rows of its own table goes stale as they change anyway.

**Proof.** [test.py](index-expression-self-read/test.py): 11 cases, one database each, so a crash shows as an exit code. Self-reads via min, count, a correlated subquery, a nested one, EXISTS, a UNION, and a unique index; controls with other tables, plain expressions and a partial index. 7 red on master, [green 11/11](index-expression-self-read/green-2026-12-05.md).

**Found here, fixed on #3129's branch too.** The view-cycle walker (`collectViewSources`) had the same blind spot for aggregates and unions; fixed there in `59386b80e0`.

**Branch.** `fix/index-expression-self-read` (`73cdc94e0a`), PR text in [PR.md](index-expression-self-read/PR.md), not posted.
