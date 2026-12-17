# Review g6 - checking literal DEFAULT values at DDL time (#1497, #4455)

Patch: `fix/gh-1497` at 06063933d3 on b84db08316 (seven commits). 06063933d3 only rewords
three comments on top of 2e91c5d5c4. The patch build's `plugins/libEngine14.dylib` and the
`dft` engine the suites ran on are byte for byte the same (`cmp`).

Builds, both embedded:

- **master** - `/Users/mac/projects/phoenix-engines/ovl-m`
- **patch** - `/Users/mac/projects/phoenix-slots/dcc-fix/gen/Release/firebird`

Scripts and outputs are in `/private/tmp/claude-501/s/708443145185/scratchpad/rev1497f/`.
`run.sh <m|p> <file> [charset] [dialect]` makes a fresh database and `both.sh <file>` runs
both builds and writes `<file>.diff`. I re-ran `test.py`: 83 passed on the patch, 53 passed
and 30 failed on master (27 bad defaults accepted, 3 INSERTs that then trip over them).

Every round-5 item is done or close to it. I found no correctness bug in the engine code.
What's left is how two pieces of evidence and one firebird-qa change read to a maintainer.

---

## Round-5 items

| g5 | Item | Now |
|---|---|---|
| 1 | Debug build on the final commit | Done. `summary.log` opens with 06063933d3, 0 asserts in both `firebird.log`s. `cases.sql` now carries the same 83 named cases as `test.py` (names compared, no difference), in a UTF8 database. |
| 1 | Full suite on the final commit | Run on the final engine bytes, but see finding 1. |
| 1 | `QA_LINE` | Filled in. `CI_LINE` is still open, CI is queued. |
| 2 | Name the two changed qa tests | Done, each on its own pushed branch (`789e7d1b`, `41e954a9`). See finding 2 on `core_1842`. |
| 3 | Negate-branch comment | Reworded, see finding 6. |
| 4 | ALTER TABLE case in the qa test | Done (`36706f2b`): one accepted `set default 'xx', type varchar(2)` that the INSERT then uses, one refused `'xxx'` into the final `varchar(2)`, both ASCII. junit: passes on `dft`, fails on `ovl-m`. |
| 5 | `test.py` comment / UTF8 row / rename swap | Comment fixed. No UTF8 row and no swap row, see finding 7. |
| 6 | Package body and column name in Compatibility | Done, both lines are there. |
| 7 | Array comment, style | Reworded. The helpers weren't added; that was optional. |

---

## 1. Should-fix - the full-suite sentence compares two different firebird-qa trees

PR.md: "The full firebird-qa suite has 123 failures on master and 123 with the change. Only
the two tests below fail with the change and not on master."

`gate-2026-12-17-suites.log` lists three tests that fail with the change and not on master:
`core_1842`, `gh_4852` and `test_dsql_domain_06`. It also lists two the other way round:
`core_4880` and `gh_5629`. The cause is the trees, not the patch:

- The master run is `ovl-m-full.log` from 2026-12-15, on firebird-qa `b9830144`. That tree
  carries `gh_5629_test.py`, the red test for our unmerged #5629 fix.
- The patch run is `dft-full.log` from today, on firebird-qa `57493305`
  (`QA_SRC=firebird-qa-wt/gh-4852`). That tree carries `gh_4852_test.py`, the red test for
  our unmerged #4852 fix, which isn't in the master tree. Its failure is the plan difference
  #4852 is about, nothing to do with defaults.
- `core_4880` is a timing test. Master failed it with a ratio of 0.56 against a threshold of
  0.55.

So the sentence is right once you know all that, but the gate log, as filed, contradicts
it, and "123 and 123" is a coincidence of two different test sets. `dft-gate.sh` also says
"fix 15281c8eca" and "the same qa base (bad2edc0)"; neither is what ran. The subset run is
fine: both builds ran the same 169 tests on `57493305`, and only `core_1842` and
`test_dsql_domain_06` differ.

**Fix:** either run master's full suite on `57493305` (an hour), or add three lines to the
gate log that explain `gh_4852`, `gh_5629` and `core_4880`, and fix the script's header.
Then make the PR say the full runs used the same tree, or drop the "123 and 123".

## 2. Should-fix - the `core_1842` update stops testing CORE-1842 on 6.0

`core_1842` is "DEFAULT values are unnecessary evaluated": a bad default must not be
touched when the INSERT gives a value. The update keeps that on 3.0-5.0. On 6.0 it expects
the CREATE TABLE to fail and then three "Table unknown" errors. That checks #1497 a second
time and nothing of CORE-1842, and a firebird-qa maintainer is likely to say so. It also
fails on any 6.0 build without this patch, so the two PRs have to land together. The PR
doesn't say that.

A context variable keeps the test's meaning, because the patch doesn't check those.
Measured (`a1.sql`), the same on both builds:

```sql
create table tb_date (id int not null primary key, f_date date default user);
insert into tb_date (id, f_date) values (1, '09-MAY-1945');  -- ok, 1945-05-09
insert into tb_date (id) values (2);  -- conversion error from string "SYSDBA"
```

With `default user` on 6.0 (or on every version), the test passes on master and on the
patch, the version split for the error lines goes away, and the merge order stops
mattering. The catch: a later change that checks context variables would break it again.
That's worth a line in the test's docstring.

## 3. Should-fix - "No change to ... replication" isn't quite true

Read in source: `Applier::executeSql()` (`jrd/replication/Applier.cpp` ~1026) replays a DDL
statement with the database's dialect, the charset, the search path and the owner. It
doesn't carry the session's DECFLOAT traps. The patch makes a DDL's outcome depend on them.
Measured on the patch build (`tr.sql`, `tr2.sql`):

- `set decfloat traps to;` then `decfloat(16) default 1e400` is accepted, and an INSERT stores
  `Infinity`.
- The same CREATE TABLE with the default traps is refused with "Decimal float overflow".

Theory, not run on a replica: a primary session with traps off can commit that DDL, and the
replica's applier, with the default traps, refuses it and stops applying. It's a narrow
case and PR.md already names the DECFLOAT example, but it's the one place the
compatibility list claims "no change" for something the patch can change.

**Fix:** one line under Compatibility: "A DDL statement that a replica applies uses the
replica's default settings. Thus a default that the primary accepts only with DECFLOAT
traps off fails on the replica." Or take "replication" out of the "No change" list.

## 4. Nit - the Summary is longer than the template allows

The template wants "Fixes #NNNN." and 1-3 sentences. PR.md has "Fixes #1497.", the #4455
sentence and three more, so four. Folding "Before this change, the DDL was accepted and
every later INSERT or call that used the default failed" into the code block (it's already
there as `-- before:`) brings it to three. Sentence lengths are inside the ASD-STE100
limits; the longest descriptive one has 25 words. The attribution line matches the
template word for word.

## 5. Nit - the squash message is from round 1

PR.md says the seven commits get squashed. The only "Fix #1497" body is d7b01a056c's, and it
doesn't mention the ALTER TABLE deferral, the array skip or the text-held numerics.
Its "Covers CREATE/ALTER TABLE" now hides the most interesting rule. Draft the squashed
message in PR.md so it isn't written in a hurry.

## 6. Nit - the negate-branch comment still reads as if the guard can fire

"Negating the minimum of a type would overflow, so such a value is left to the engine" is
true in general, but g5 showed no 6.0 literal reaches either `return` (hex literals are
built unsigned, `NUMBER32BIT`/`NUMBER64BIT` are never negative). A maintainer reading it
will look for the case. "Can't happen with 6.0's lexer, kept as a guard" says what it is.

## 7. Nit - carried over from g5

- `test.py` still has no rename-swap row (g4's `r1`, accepted) and no UTF8 row. The debug
  run covers UTF8 for all 83 names. There, `default-then-type` fails on both builds with
  master's "must be at least 4 characters" (g3 note B), so a UTF8 row in `test.py` would
  need an explicit character set to say anything.
- `core_1075_test.py`: "Checked on 6.0.0.SNAPSHOT_BUILD with the fix" - firebird-qa notes
  usually name the build and hash.
- The three firebird-qa commits say "(#1497)". In the firebird-qa repo that links
  firebird-qa's own #1497, not the Firebird issue (the same trap as the fork's no-#N rule).
  Use "issue 1497" or the full URL.
- PR.md's "Verified on" gives the commit but not the snapshot date the template asks for.

---

## What I checked that holds

Measured unless marked as read in source.

- **`test.py`** - 83/83 on the patch; on master 30 fail, which is 27 bad defaults accepted
  plus 3 INSERTs that use them. The PR's 27 / 39 / 17 split matches the file (40 "ok"
  rows include one call with no result).
- **Released versions** - `versions-2026-12-17.txt`: 3.0.14, 4.0.7, 5.0.4 and master
  accept the CREATE TABLE and fail the INSERT.
- **Subset** - `ovl-m-sub` and `dft-sub` on the same tree; only the two updated tests
  differ. The list has 169 tests, as the PR says.
- **Updated qa tests** - `core_1842` passes on the patch and fails on master (finding 2);
  `test_dsql_domain_06` passes on both, as the PR says.
- **ALTER DOMAIN with SET and DROP DEFAULT** (`a1.sql`) - on master,
  `set default 'xx' drop default` and `drop default set default 'xx'` both store `'xx'`.
  SET wins in either order. So the patch is right to refuse them, unlike ALTER TABLE, where
  a later DROP DEFAULT really drops. That's why `test_dsql_domain_06` needed new letters
  even on a line that ends in `drop default`.
- **ALTER TABLE SET then DROP DEFAULT** - accepted on both builds, no default left.
- **Template** - sections, order and the attribution line match `firebird-issue-pr`; the
  Diagram section is left out, which the template allows.
- **Read in source** - the 06063933d3 delta is comments only. `deferredDefaults` is set only
  inside `AlterRelationNode::execute()` through `AutoSetRestore`, so CREATE TABLE never
  defers.

---

**Verdict: merge after fixes** - findings 1 to 3 are evidence and text: the gate log or a
same-tree master run, a `core_1842` that still tests CORE-1842 on 6.0, and one line on
replication. No engine change is needed.
