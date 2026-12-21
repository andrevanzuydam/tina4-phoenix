# Posted 2026-12-21 as https://github.com/FirebirdSQL/firebird/pull/9480 (Andre: "put the prs in regardless"), with the debug build, firebird-qa and fork CI still running

**Title:** Backport of #7940 to 5.0: ALTER COLUMN TYPE ignores a new character set (#4538)
**From:** `andrevanzuydam/tina4-phoenix:fix/gh-4538-v5` (`69ea6b0fb1`) **into** `FirebirdSQL/firebird:v5.0-release` (`e0329c79cd`)

---

On 5.0, `alter table t alter column c type varchar(20) character set utf8` succeeds and leaves the column in its old character set. This backports the fix from master, with a second commit for the crash it brings along (#9471).

```sql
create table t (id int, note varchar(20) character set win1250);
commit;
alter table t alter column note type varchar(20) character set utf8;
-- 5.0.5: no error, NOTE is still WIN1250. With this change: UTF8
```

**Commits**
1. `11dec10f9f` by @aafemt, cherry-picked. One conflict: `charSetId.specified` in 5.0 is `has_value()` in master.
2. A fix for #9471, which also fixes #9472. `DDL_resolve_intl_type()` looked for the old column in `relation->rel_fields`. After `alter v to v2` in the same statement there is no `V2` in that list, and after another clause on `V` it finds a copy without a character set. `modifyField()` now passes the character set and collation it has just read from the system tables.

**Why fix it and not refuse the statement**
- 5.0 already does this conversion, with data in the table, when the new type is a domain. Refusing it here would only make the two forms differ.
- The rows keep their data: accented WIN1250 text reads back as the right UTF8 bytes, and the index is rebuilt.
- Today a user is told that the column was changed when it was not.
- It is still not a tool to migrate a whole database. If a stored value doesn't fit the new character set, the ALTER is accepted and reading that row fails. The domain form does the same on 5.0 today.

**What changes for existing scripts**
- An ALTER that names a character set now changes it. Until now it was ignored.
- `INTEGER` to `VARCHAR` without a character set now gives the database default. It gave NONE, except when the same statement also renamed the column.

## Testing

15 forms of ALTER, each on its own database with a row in it, Linux arm64 release builds:

| Statement, UTF8 database | 5.0.5 | + commit 1 | + commits 1 and 2 |
|---|---|---|---|
| type with a new character set | ignored | UTF8 | UTF8 |
| rename, then type | error | **crash** | keeps WIN1250 |
| set default, then type (WIN1250 column) | error | NONE | keeps WIN1250 |
| set default, then type (UTF8 column) | NONE | NONE | keeps UTF8 |
| set default, then type with a new character set | NONE | UTF8 | UTF8 |
| `INTEGER` to `VARCHAR` | NONE | NONE | UTF8 |
| rename, then `INTEGER` to `VARCHAR` | UTF8 | **crash** | UTF8 |

The other 8 give the same result on all three.

Index counts match a natural scan after a change of character set and of collation, and `gfix -v -full` finds no errors.

This PR was prepared with AI help. I reviewed all changes and ran the tests. I take responsibility for this contribution and welcome constructive critique during the review process.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
