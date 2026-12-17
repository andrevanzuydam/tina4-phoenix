# Review g2 - checking literal DEFAULT values at DDL time (#1497, #4455)

Patch: `fix/gh-1497` at fd97a6f637 against b84db08316, the whole diff (three commits).
Builds: master `phoenix-engines/ovl-m` and the patch `phoenix-slots/dcc-fix/gen/Release/firebird`
(engine built 11:44, after the last source edit at 11:43), embedded, isql.
Scripts and outputs are in `/private/tmp/claude-501/s/708443145185/scratchpad/rev1497b/`
(`t4.sql` to `t11.sql`, `cases1.txt`, `cases2.txt`, `cmp.py`).

## What holds up

- **Literal kinds, dialect 3** (`cases1.txt`, 89 cases) - every case master accepts at INSERT the patch accepts at DDL, with the same stored value. Every case master refuses at INSERT the patch refuses at DDL, with the same error text and SQLSTATE, prefixed by "unsuccessful metadata update / -CREATE TABLE ... failed". Covered: smallint/integer/bigint limits both signs, `-9223372036854775808`, `9223372036854775808`, hex (`0xFFFF`, `0xFFFFFFFF`, `0x80000000`, `0x8000000000000000`, `0xFFFFFFFFFFFFFFFF`), INT128 limits and one past, NUMERIC rounding at the edge (`99.995` into numeric(4,2)), `-0` and `-0.0e0`, double/float overflow, DECFLOAT overflow and NaN/Inf/sNaN strings, strings into numeric, date, time, time zone, timestamp and boolean targets, boolean into integer, date literals into time and varchar, CHAR/VARCHAR truncation in UTF8, ASCII, NONE, OCTETS and WIN1252.
- **Dialect 1** (`cases2.txt`, 16 cases) - same result: equal values, equal errors moved to DDL. DSQL keeps `1.5` as text in dialect 1 and CVT_get_numeric() makes it an exact int64, as LiteralNode::parse does, so rounding matches.
- **Routine parameters** (`t1`-`t3`, `t8`) - procedure, function, CREATE OR ALTER, RECREATE, package header. The default is already through doDsqlPass() before the check, so introducers (`_win1252`, `_none`, `_octets`, hex strings) land the same as on master. I tried to find a charset case that passes on master and fails on the patch, and didn't.
- **Domains and ALTER COLUMN SET DEFAULT** (`t6`) - UTF8 character length, collations, `SET DEFAULT ... TYPE` in one ALTER DOMAIN, domain-based columns, blob and array domains skipped.
- **TYPE-only changes** (`t7`) - an existing default isn't re-checked when only the type changes, but checkUpdate() only lets types widen. Six attempts to narrow past an existing default were all refused by master's own rules, so there's no gap to close.
- **gbak** - a master backup holding `date default ''`, `smallint default 99999` and a bad procedure default restores on the patched gbak (rc 0).
- **Side effects** - only LiteralNode and NegateNode(LiteralNode) are evaluated, so nothing with side effects runs.
- **Buffer** - `HalfStaticArray<double, 16>` gives 8-byte alignment. type_alignments[dtype_int128] is sizeof(SINT64), so the engine stores INT128 at 8-byte alignment in records too. Abseil's 16-aligned int128 is only built for big-endian targets (configure.ac).

## Findings

1. **should-fix - ALTER TABLE with SET DEFAULT before TYPE in one statement is refused.**
   `alter table ta alter c1 set default 'éé', alter c1 type varchar(2) character set utf8` (c1 is varchar(1) utf8) is accepted on master, and the end state is valid. The patch refuses it with "string right truncation / expected length 1, actual 2", because each clause runs in order and the default is checked against the type before the second clause (`t6.sql`). The same pair in the other order works. ALTER DOMAIN handles this on purpose (the check sits after updateRdbFields()), so the two statements now disagree. Either defer the column check to the end of AlterRelationNode::execute, or say in the PR that the order matters for ALTER TABLE.

2. **should-fix - warnings from prepare are lost when a routine default is a literal over 18 digits.**
   Dialect 1, `create procedure wp (d date = '2020-01-01', n double precision = 99999999999999999999) as begin end`: master shows "SQL warning code = 301 / DATE data type is now called TIMESTAMP"; the patch shows nothing (`t9.sql`). The same procedure with `n double precision = 1` keeps the warning on both. CVT_get_numeric() takes its overflow path for the long literal and calls `tdbb->tdbb_status_vector->init()`, and in CreateAlter{Procedure,Function}Node::dsqlPass that vector holds the statement's prepare warnings. Tables and domains keep the warning, since their check runs at execute. Wrap the call in a ThreadStatusGuard (or save and restore the warnings) so CVT_get_numeric() clears a status of its own.

3. **nit - dead code in the NegateNode branch.**
   MAKE_constant() always sets litNumStringLength for dtype_double, dtype_dec128 and dtype_int128, so those three cases under `else if (negate)` never run. The `MIN_SLONG` guard can't trigger either: 2147483648 never lexes as NUMBER32BIT, and every 8-digit hex value comes through as a positive int64 (`integer default 0x80000000` is out of range on both builds). What's left is int64 and long. Trimming it makes the function shorter and removes `Int128::neg()` on a value nobody tested.

4. **nit - the dtype to length switch is a copy of LiteralNode::parse.**
   The five-way switch after CVT_get_numeric() is the same as the one in ExprNodes.cpp. A small static helper on LiteralNode, used by both, keeps them from drifting.

5. **nit - CreateDomainNode builds the target twice.**
   `dsqlScratch->domainValue` was made from the same `type` with DsqlDescMaker::fromField() a few lines above; the new `dsc target` can reuse it.

6. **nit - routine errors carry a different first line.**
   Tables and domains fail at execute with "unsuccessful metadata update / -CREATE TABLE ... failed / -...". Routines fail at prepare with "CREATE PROCEDURE ... failed / -..." and no "unsuccessful metadata update" (`t8.sql`). SQLSTATE matches master's call in both (22001, 22003, 22018). It's how prepare-time DDL errors already look, so it's worth a line in the PR, not a change.

7. **nit - say in the PR what now changes for users.**
   - A metadata script from `isql -x` of a database that already holds a bad default won't replay; gbak restore is unaffected (tested).
   - The check follows the DDL session's settings. With `set decfloat traps to;`, `decfloat(16) default 1e400` is accepted and inserts store Infinity, while a session with the default traps refuses the same DDL (`t11.sql`, identical on both builds at INSERT).

8. **nit - commits.** Three commits, two of them review follow-ups. Squash to one "Fix #1497 - ..." before it goes upstream.

## Verdict

merge after fixes
