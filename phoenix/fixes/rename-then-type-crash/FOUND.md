# ALTER TABLE renaming a column and changing its type in one statement crashes the engine (master only), and a TYPE clause after another clause loses the column's character set (all versions)

Found 2026-12-17 by review g3 of issue 1497 (`../default-type-check/review-g3.md`, side note A). Not ours to fix inside 1497: a separate bug, and a regression, so it gets an issue (repro, versions, bisected commit, firebird-qa test, patch offer) that Andre reads before it's posted.

## Repro ([repro.sql](repro.sql))

```sql
create table q5 (id int, v varchar(1));
commit;
alter table q5 alter v to v2, alter v2 type varchar(2);
```

## Measured (2026-12-17)

| Build | Result |
|---|---|
| `LI-V3.0.14.33856` (docker) | survives, column renamed and widened |
| `LI-V4.0.7.3271` (docker) | survives |
| `LI-V5.0.4.1812` (docker) | survives |
| master `b84db08316` (macOS arm64, embedded) | isql exit 139 (SIGSEGV) |
| master `b84db08316` (Linux arm64 debug) | SIGSEGV in `DDL_resolve_intl_type` (ddl.cpp:413, `resolved_type` null), from `dsql_fld::resolve` (dsql.cpp:150) in `AlterRelationNode::modifyField` |

## A second bug in the same area - old, not a regression (corrected 2026-12-17)

Review g3 (side note B) saw master refuse, in a UTF8-default database:

```sql
create table sb (id int, v varchar(1));        -- no character set of its own: UTF8
commit;
alter table sb alter v set default 'x', alter v type varchar(2);
-- master: New size specified for column "V" must be at least 4 characters.
```

I first logged this as a second regression, because 5.0.4 "accepts" it. **That was wrong.** Measured with [repro-charset-lost.sql](repro-charset-lost.sql) ([output](charset-lost-2026-12-17.txt)):

| Build | After the ALTER |
|---|---|
| `LI-V3.0.14.33856`, `LI-V4.0.7.3271`, `LI-V5.0.4.1812` | accepted, and the column's character set is now **NONE** (id 4 -> 0, 4 bytes -> 2); inserting 'éé' fails |
| master `b84db08316` | refused with the message above; the column stays UTF8 |

So the old bug: when a TYPE clause follows another clause on the same column in one ALTER TABLE, and the column has no character set of its own, the TYPE clause loses the column's character set and stores NONE - silently, on every released version. A bisect of the refusal ([log](bisect-utf8-2026-12-17-linux.txt)) lands on `991799369b`, **our own fix for #5036 (#9430, merged 2026-12-09)**: its check refuses a change to NONE that shrinks the bytes, so master now stops the damage, but with a message about the size, not the lost character set. #9430 didn't cause the bug, it exposed it.

That's a separate issue (metadata damaged on 3.0-5.0, wrong error on 6.0), with its own test; the TYPE clause should keep the column's character set as it does when it's the only clause.

## Searched before logging

PRS.md, triage/LOG.md, NOTES.md: nothing. Upstream issues (rename + type, alter column rename type crash): nothing that matches.

## Bisect (measured, 2026-12-17, Linux release builds in docker `fb9280`)

`git bisect run` between the 5.0 branch point `4f47587a72` (checked first: survives) and master `b84db08316` (crashes), with [rtc-step.sh](rtc-step.sh): build, run [repro.sql](repro.sql), crash = bad. Log: [bisect-2026-12-17-linux.txt](bisect-2026-12-17-linux.txt).

**First bad commit: `11dec10f9f` "Fix both parts of #7924 (#7940)"** (Dimitry Sibiryakov, 2024-01-22). Its parent `541d4fe9da` survives. The commit isn't on `v5.0-release`, which fits 5.0.4 surviving.

Read in source, not measured: the commit makes `DDL_resolve_intl_type` take the existing column's character set only when the clause names none, and stops attaching the database default when modifying. After `alter v to v2` in the same statement, the lookup of `v2` (`field->fld_next`) finds nothing, so `resolved_type` stays null and line 413 dereferences it. Whether the UTF8 size error comes from the same commit isn't measured yet.

## Two regressions, not one (measured, 2026-12-17)

[rtc-pair.sh](rtc-pair.sh) built `541d4fe9da` (the parent) and `11dec10f9f` and ran both repros in a UTF8 database ([output](pair-2026-12-17-11dec10f9f.txt)):

| Build | rename then TYPE | UTF8 SET DEFAULT + TYPE |
|---|---|---|
| `541d4fe9da` | survives | both statements pass |
| `11dec10f9f` | **SIGSEGV** | both statements pass |
| master `b84db08316` | SIGSEGV | **"must be at least 4 characters"** |

So the size error came from another commit: the bisect with [rtu-step.sh](rtu-step.sh) / [rtu-bisect.sh](rtu-bisect.sh) found `991799369b` (our #9430), and the section above explains why that's not a regression.

## Next

- The second bisect's result.
- A firebird-qa test for each, red on master, green on 5.0.4.
- Issue draft for the crash: [ISSUE.md](ISSUE.md) (2026-12-18), waiting on Andre. qa test pushed to the fork. Not run on 5.0.4 under pytest yet.
- Then the firebird-qa test (red on master, green on 5.0.4) and the issue draft in the project's template.
- 2026-12-18: charset-loss test pushed (firebird-qa fork `fix/type-clause-charset-test`, `eebde039`, red on master) and issue draft [ISSUE-charset.md](ISSUE-charset.md), waiting on Andre. Measured: TYPE alone keeps UTF8 on 5.0.4 and master; on 5.0.4 even `type varchar(2) character set utf8` after SET DEFAULT stores NONE ([repro-charset-named.sql](repro-charset-named.sql)); master keeps UTF8 with the name.
- 2026-12-18: posted on Andre's "Post both": [#9471](https://github.com/FirebirdSQL/firebird/issues/9471) (crash, regression from 11dec10f9f) and [#9472](https://github.com/FirebirdSQL/firebird/issues/9472) (charset becomes NONE). qa tests renamed gh_9471 / gh_9472 on the fork; qa PRs not opened yet.
