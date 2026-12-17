# ALTER TABLE renaming a column and changing its type in one statement crashes the engine (master only)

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

## A second symptom, maybe the same cause ([repro-utf8-size.sql](repro-utf8-size.sql))

Also found by review g3 (side note B). In a database whose default character set is UTF8, a column with no character set of its own:

```sql
create table sb (id int, v varchar(1));
commit;
alter table sb alter v set default 'x', alter v type varchar(2);
-- master: New size specified for column "V" must be at least 4 characters.
-- 5.0.4: accepted. ALTER ... TYPE on its own is accepted on both.
```

Measured 2026-12-17 on `LI-V5.0.4.1812` (docker, UTF8 database) and master `b84db08316`. With an explicit `character set utf8` on the column, master accepts it too. Theory, not measured: both symptoms come from `modifyField` resolving the column's type a second time in one statement, after an earlier clause changed its metadata. The bisect should say whether one commit brought both.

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

So the size error came later, from another commit. Its own bisect runs from `11dec10f9f` to master with [rtu-step.sh](rtu-step.sh) / [rtu-bisect.sh](rtu-bisect.sh). Each regression gets its own issue.

## Next

- The second bisect's result.
- A firebird-qa test for each, red on master, green on 5.0.4.
- Issue drafts in the project's template, for Andre to read.
- Then the firebird-qa test (red on master, green on 5.0.4) and the issue draft in the project's template.
