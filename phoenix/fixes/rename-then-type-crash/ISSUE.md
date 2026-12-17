# Issue - posted 2026-12-18 as https://github.com/FirebirdSQL/firebird/issues/9471 (final text in ISSUE-posted-9471.md)

**Title:** Crash on ALTER TABLE that renames a column and changes its type in one statement (regression in 6.0)

---

### Summary
The engine crashes when one ALTER TABLE statement renames a column and then changes the type of the new name. The crash is new in Firebird 6.0. Versions 3.0 to 5.0 rename and widen the column.

### Environment
| Item | Value |
|---|---|
| Server version | `6.0.0.2575` master `b84db08316` (own build) |
| Package | own build of master `b84db08316` (snapshot of 2026-12-15) |
| OS/CPU | macOS arm64; Linux arm64 (Docker) |
| ServerMode | Embedded |
| Client lib version | the same build |
| Connection | embedded |
| Driver/Version | isql |
| ODS/Page/Dialect/Charset | 14 / default / 3 / NONE and UTF8 |
| Non-default settings | none |

### Steps to reproduce
Delete `repro.fdb` before each run.
```sql
set bail on;
set list on;
create database 'repro.fdb';
create table q5 (id int, v varchar(1));
commit;
alter table q5 alter v to v2, alter v2 type varchar(2);
commit;
select 'survived' as result from rdb$database;
```

### Expected result
```
RESULT                          survived
```

### Actual result
isql ends with exit code 139 (SIGSEGV). There is no error message.

### Affected versions
| Version (full) | Result |
|---|---|
| LI-V3.0.14.33856 | OK |
| LI-V4.0.7.3271 | OK |
| LI-V5.0.4.1812 | OK |
| 6.0.0.2575 master `b84db08316` | FAIL (SIGSEGV) |

Regression. `git bisect` from the 5.0 branch point `4f47587a72` (OK) to `b84db08316` (FAIL), with Linux release builds:
- last good: `541d4fe9da`
- first bad: `11dec10f9f` "Fix both parts of #7924 (#7940)"

### Analysis
Debug build (Linux arm64): the crash is a null `resolved_type` in `DDL_resolve_intl_type()` (`ddl.cpp:413`). The call comes from `dsql_fld::resolve()` (`dsql.cpp:150`) in `AlterRelationNode::modifyField()`.

Hypothesis: since `11dec10f9f`, `DDL_resolve_intl_type()` takes the character set of the existing column when the clause names none. After `alter v to v2` in the same statement, the lookup of `V2` finds no stored column, so `resolved_type` stays null.

### Workaround
Run the rename and the type change as two ALTER TABLE statements.

### Additional data
- firebird-qa test: `tests/bugs/gh_NNNN_test.py` on [andrevanzuydam/firebird-qa:fix/rename-then-type-crash-test](https://github.com/andrevanzuydam/firebird-qa/tree/fix/rename-then-type-crash-test). It fails on master. I will open a PR with it, and I can also send a fix if that helps.
- A different, older bug is near this one: a TYPE clause after another clause on the same column can lose the character set of the column. I will report it on its own.

---
This text was prepared with AI help. I ran the test and checked all results. I take responsibility for this report and welcome constructive feedback.
