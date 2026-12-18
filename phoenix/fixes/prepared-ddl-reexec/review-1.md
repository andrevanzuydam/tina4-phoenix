# Review 1: fix/prepared-ddl-reexec (37a86252c2 on master 3522fcbad6)

Adversarial review, read-only. Labels: **measured** (ran it), **read** (in source), **theory** (reasoned, not run).

Extra repro script: `/private/tmp/claude-501/s/708443145185/scratchpad/review/extra.py` (cases A-R), run on `pra-m` (master) and `pra-f` (fix), embedded, 3 executions of one prepared statement, commit after each.

## Claims in the commit message

All hold.

- `DsqlDdlStatement::dsqlPass` stores its scratch and `createRequest` hands the same one to every `DsqlDdlRequest` (src/dsql/DsqlStatements.cpp:242-290). The scratch pool is the statement's and is deleted in `~DsqlDdlStatement`. **read**
- `saveRelation` returns the stored relation whenever `FLAG_METADATA_SAVED` is set, without checking it is non-null (src/dsql/DdlNodes.epp:868-872). `AlterRelationNode::execute`'s catch nulls `relation` and leaves the flag (DdlNodes.epp:10993-11000). **read**
- Red/green: failing ALTER gives "Table ... does not exist" on later runs on master; prepared CREATE OR ALTER VIEW fails on run 3 on master (case J); the fix passes both. **measured**
- Stale relation after a *successful* ALTER: it comes from `METD_get_relation`, cached in `tra_cache_rels` and allocated in the transaction pool (metd.epp:708-735, tra.h:326). On master, after a commit, the next execution reads a freed `dsql_rel` (`rel_name` in the debug assert, `rel_flags` at DdlNodes.epp:10473). Master release build passes cases I/L anyway, so this one is a use-after-free that happens to survive. **read + theory** (no ASAN build to prove it)

## Findings

### F1. None of the readers needs a value from prepare or from an earlier execution. Severity: none (confirms the fix)

The only writers of `relation` / `FLAG_METADATA_SAVED`: `saveRelation` (DdlNodes.epp:896-897, called only from `execute` at 9754, 10471, 12349), the ALTER catch (10995), and the drop-schema `AutoSetRestore` (19122-19124). None is in `dsqlPass`. The readers: `saveField` (847), `defineField` (7440), `modifyField` (11040), `METD_get_relation` (metd.epp:708), the `fb_assert` in ddl.cpp:286. All of them run inside `execute`, after `saveRelation` has run in the same execution, so the last execution's value is never needed. **read**

CREATE TABLE AS SELECT runs `defineQueryColumns` before `saveRelation` (DdlNodes.epp:9751-9754). With the fix it sees `relation == nullptr` and not the previous run's table, which is right. **read**

### F2. All the entry points go through DsqlDdlRequest::execute. Package item scratches don't, but nothing breaks. Severity: low (note only)

- Statement cache: caches DML only (`isStatementCacheActive && dsqlStatement->isDml()`, dsql.cpp:685), so two requests never share a DDL scratch. **read**
- EXECUTE STATEMENT: EDS reuses its prepared internal statement when the text repeats, and that runs through `DsqlDdlRequest::execute`. Case H (an EXECUTE BLOCK that runs the same failing `alter table t alter b to c` in a loop, drops C, then tries again) fails on master and passes with the fix: so the bug also reaches PSQL through EXECUTE STATEMENT, and the fix covers it. **measured**
- Nested executes in one statement (RecreateNode drop+create, DdlNodes.h:220-227; CREATE OR ALTER; drop-schema FK loop) share one scratch and one top-level clear. The drop-schema loop already saves and restores both values around its nested `AlterRelationNode::execute` (DdlNodes.epp:19120-19133); that's an upstream precedent for this kind of reset, and it can stay as it is. **read**; RECREATE TABLE (with computed column), RECREATE VIEW, CREATE TABLE with CHECK, ALTER TABLE ADD computed: ok/ok/ok on both engines (cases A-D). **measured**
- Package items (`CreateAlterPackageNode::executeItems`, PackageNodes.epp:1214-1240 and 1583-1655) call `executeDdl` with each item's own scratch, made in `dsqlPass` (PackageNodes.epp:952, 1450). The fix doesn't clear those. A packaged temporary table re-runs `CreateRelationNode::execute` with `FLAG_METADATA_SAVED` still set and gets the previous execution's `dsql_rel` back (statement pool, so not dangling). Prepared RECREATE PACKAGE / CREATE OR ALTER PACKAGE with a temporary table, three times, plus a failing one: same results on master and fix, columns correct (cases E, F, P). **measured**: no symptom found. **theory**: the reused relation picks up duplicate `rel_fields` on each run, which only matters if something resolves the table's own columns during its creation (computed/check), and packaged temporary tables don't allow those.
- LTT: CREATE LOCAL TEMPORARY TABLE and ALTER of an LTT (add, rename, failing rename): same on both engines (cases G, M, N, O). **measured**

Suggestion (optional): put the clear inside `DdlNode::executeDdl` (Nodes.h:222) instead, so the package items get it too. It would also run for nested `executeDdl` calls, though, and those are exactly the package items, so it's safe. But it widens a four-line fix into a shared header for no measured gain. I'd keep it where it is and say in the PR that package items keep their own scratch.

### F3. Start of execute() is the right place. Severity: none

- Clearing the flag in the ALTER catch instead would fix only the failed-ALTER case. It leaves the stale view relation (case J) and the freed transaction-pool pointer after a successful ALTER.
- Clearing at the end of execute would need a try/finally around `executeDdl` and still leaves the pointer dangling until then. The start runs before any reader, mirrors the `FLAG_ACTUAL_LTT_DDL` reset on the line above (added by Adriano in 68b1b14d79), and doesn't touch nested executes. **read**

### F4. Memory. Severity: low

- Between executions `internalScratch->relation` can still point into a committed transaction's freed pool (after a successful ALTER). Nothing reads it before the next `execute` clears it, and `~DsqlDdlStatement` only deletes the scratch pool. Harmless. **read**
- New: CREATE TABLE / CREATE VIEW now allocate a fresh `dsql_rel` in the request (= statement) pool on every execution, where master reused one. It's freed with the statement; the `dsql_fld` blocks from `saveField` were already allocated per execution on master. Bounded by statement lifetime; not worth a change. **read + theory** (not measured)

### F5. Same class, not fixed: `regularCacheValid` is per scratch too. Severity: low, **theory**

`METD_get_relation` checks `transaction->tra_mdc_version` against the metadata cache only once per scratch (metd.epp:716-725, `DsqlCompilerScratch.h:395`). A DDL scratch lives across executions and transactions, so from the second execution on that check is skipped. I couldn't build a case where it shows: a new transaction starts with an empty `tra_cache_rels`, and ALTER removes its own entry. Suggest mentioning it in the PR as noticed and left alone, or resetting it on the same lines (`internalScratch->regularCacheValid = false;`) if a maintainer prefers one reset point for all per-execution scratch state. Don't add it without a red test.

### F6. Separate bug found: prepared CREATE TABLE AS SELECT fails on its second execution, master and fix alike. Severity: out of scope, worth its own issue

Case Q: `create table n as select a, b from t`, prepared once, `drop table n` before each re-run: run 1 ok, run 2 fails with a duplicate key on RDB$RELATION_FIELDS for field A, on both engines. **measured**. Cause **read**: `CreateRelationNode::defineQueryColumns` (DdlNodes.epp:10037ff), called from `execute`, appends a fresh `AddColumnClause` to the node for every select-list item each time, so the second run defines A and B twice. Same family as this fix (execute mutating state that outlives one execution), but in the node and not the scratch; CTAS is new in 6.0 and unreleased. Not a blocker for this PR; log it in triage and keep it out of this commit.

### F7. Style. Severity: none

Three tabs, `//` comment, `nullptr` (14 uses in DsqlRequests.cpp vs 3 `NULL`, and the neighbouring code uses `nullptr`). No trailing whitespace. Matches the file. **read**

### F8. Packaging for upstream. Severity: medium (must do before posting)

- **No upstream issue or PR found.** 15 `gh search issues/prs` in FirebirdSQL/firebird, open and closed: "prepared ALTER TABLE execute again", "Table unknown second execution prepared", "FLAG_METADATA_SAVED", "saveRelation", "prepared DDL re-execute", "prepared statement DDL executed twice", "dsqlScratch->relation", "create or alter view prepared", "re-execute DDL statement", "prepared alter table", "execute DDL twice", "prepared DDL", "Table unknown prepared", "DDL statement executed second time", "alter table prepared statement fails". Only hits: PR #9383 (memory leaks in DDL/metadata cache; touches `saveField` pools, doesn't touch this flag) and unrelated feature PRs. **measured**
- The bug is in 3.0.14 and 5.0.4 too, so Firebird's convention wants an issue first and the commit as "Fix #NNNN - <title>". The qa test still says `issue-NNNN`.
- qa-test.py is marked `@pytest.mark.version('>=3.0')`. Until the fix is backported it fails on 3.0/4.0/5.0 runs, and the CREATE OR ALTER VIEW part wasn't checked on 5.0.4 or 3.0.14 at all. Set the marker to the versions that will carry the fix, or check the view part on 5.0.4 first.
- Backport: v5.0-release `DsqlDdlRequest::execute` (DsqlRequests.cpp:1042ff) has the same shape without the LTT line, and its ALTER catch (DdlNodes.epp:7906-7911) is the same, so the four lines apply by hand. **read**
- Say in the PR that EXECUTE STATEMENT reaches the bug too (case H): that makes it a PSQL problem and not just a client-API one, which helps the case for a backport.

## Summary

The change is correct, in the right place, and complete for every path that runs through `DsqlDdlRequest::execute`, EXECUTE STATEMENT included. I found nothing it breaks: 18 extra cases, same or better than master on each. What's left is upstream packaging (issue number, qa test marker) plus two notes for the PR text (package item scratches, `regularCacheValid`). The CTAS re-execution bug is separate and gets its own issue.

Verdict: merge after fixes
