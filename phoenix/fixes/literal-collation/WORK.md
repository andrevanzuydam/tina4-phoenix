# #4263 [CORE3928] - a literal takes the other operand's collation (option (a), prototype)

2026-12-07. Waiting on the developers' answer to our question on the issue; this is option (a) from `phoenix/diligence/needs/4263.md`, built and proven so it's ready if they say yes.

- Fix: `fix/literal-collation` at **6b19e4375f** on andrevanzuydam/tina4-phoenix, one commit on upstream master 427c899009.
- Test: `tests/bugs/core_3928_test.py` on `fix/core-3928-test` at **50f78dda4c** on andrevanzuydam/firebird-qa (cut from upstream/master 13233fb9).
- Nothing posted, no PR opened.

## What changed and why

A string literal without COLLATE gets the connection charset's default collation. In a database whose UTF8 default is UNICODE_CI_AI, `INTL_compare()` takes `MAX(t1, t2)`, the CI_AI id (4) beats UNICODE (2), and `u_field = 'c'` finds 'c' and 'C' - but only 'c' through an index on the column. Now the literal takes the collation of the string it's compared with at DSQL time, the way a parameter already does, so the runtime never has to pick.

`LiteralNode::setOperandCollation(const dsc&)` (new, ExprNodes.cpp/.h) does it when both are text of the same character set; it sets both `litDesc` and `dsqlDesc`. Called from:

- `ComparativeBoolNode::dsqlPass` - the existing `convertLiteralToOperand` lambda: a text reference gives its collation, a non-text reference goes to `MAKE_constant_from_literal` as before. Covers `= <> < > <= >= IS [NOT] DISTINCT FROM BETWEEN`, both operand orders, and all three BETWEEN operands.
- The same lambda for `LIKE STARTING CONTAINING SIMILAR MATCHING`, with `keepString = true` so their literals are never turned into numbers or dates (the old comment's point).
- `InListBoolNode::dsqlPass` - list literals take the tested value's collation (an IN with one item already went through `=`; two items didn't, so `in ('c')` and `in ('c','x')` used to disagree).
- `DecodeNode::dsqlPass` - simple CASE and DECODE: condition literals take the test value's collation, so `case u_field when 'c'` agrees with `case when u_field = 'c'`.

Diff (`fix.diff` here: 3 files, 50 insertions, 9 deletions):

```diff
--- a/src/dsql/BoolNodes.cpp
+++ b/src/dsql/BoolNodes.cpp
@@ ComparativeBoolNode::dsqlPass
 	const auto convertLiteralToOperand =
-		[&](NestConst<ValueExprNode>& literalArg, NestConst<ValueExprNode>& referenceArg)
+		[&](NestConst<ValueExprNode>& literalArg, NestConst<ValueExprNode>& referenceArg, bool keepString)
 ...
-			if (ValueExprNode* const value = MAKE_constant_from_literal(literal, &referenceDesc))
-				literalArg = value;
+			if (referenceDesc.isText())
+				literal->setOperandCollation(referenceDesc);
+			else if (!keepString)
+			{
+				if (ValueExprNode* const value = MAKE_constant_from_literal(literal, &referenceDesc))
+					literalArg = value;
+			}
 		};
-	// Pattern matching operators (LIKE, CONTAINING, etc) compare strings, so their literals are kept as is
 	switch (blrOp)
 ...
-			convertLiteralToOperand(procArg1, procArg2);
-			convertLiteralToOperand(procArg2, procArg1);
+			convertLiteralToOperand(procArg1, procArg2, false);
+			convertLiteralToOperand(procArg2, procArg1, false);
 			if (blrOp == blr_between)
-				convertLiteralToOperand(procArg3, procArg1);
+				convertLiteralToOperand(procArg3, procArg1, false);
 			break;
+		// Pattern matching operators (LIKE, CONTAINING, etc) compare strings, so their literals are kept as is,
+		// only taking the other operand's collation
 		case blr_containing:
 ...
 		case blr_starting:
+			convertLiteralToOperand(procArg1, procArg2, true);
+			convertLiteralToOperand(procArg2, procArg1, true);
 			break;
@@ InListBoolNode::dsqlPass
+	dsc argDesc;
+	DsqlDescMaker::fromNode(dsqlScratch, &argDesc, procArg);
+
+	// String literals take the collation of the tested value, as in ComparativeBoolNode::dsqlPass()
+	for (auto item : procList->items)
+	{
+		if (const auto literal = nodeAs<LiteralNode>(item))
+			literal->setOperandCollation(argDesc);
+	}
 ...
-	// Derive a common data type for the list items
-	dsc argDesc;
+	// Derive a common data type for the list items (the arg may be a parameter typed above)
 	DsqlDescMaker::fromNode(dsqlScratch, &argDesc, procArg);
--- a/src/dsql/ExprNodes.cpp
+++ b/src/dsql/ExprNodes.cpp
@@ DecodeNode::dsqlPass
+	dsc testDesc;
+	DsqlDescMaker::fromNode(dsqlScratch, &testDesc, node->test);
+
+	for (auto condition : node->conditions->items)
+	{
+		if (const auto literal = nodeAs<LiteralNode>(condition))
+			literal->setOperandCollation(testDesc);
+	}
@@ after LiteralNode::dsqlPass
+// A string literal compared with a string of the same character set takes that string's collation,
+// as a parameter does. Otherwise the attachment's default collation could decide the comparison
+// (see INTL_compare) and the result would differ from an index lookup (see #4263).
+// A literal with an explicit COLLATE is a cast by now, so it keeps its collation.
+void LiteralNode::setOperandCollation(const dsc& operandDesc)
+{
+	if (!litDesc.isText() || !operandDesc.isText() || litDesc.getCharSet() != operandDesc.getCharSet())
+		return;
+
+	litDesc.setTextType(operandDesc.getTextType());
+	dsqlDesc.setTextType(operandDesc.getTextType());
+}
--- a/src/dsql/ExprNodes.h
+++ b/src/dsql/ExprNodes.h
+	void setOperandCollation(const dsc& operandDesc);
```

## Red and green (embedded isql, measured)

`./run.sh red.sql <engine root>` - fresh database `DEFAULT CHARACTER SET UTF8 COLLATION UNICODE_CI_AI`, `isql -ch UTF8`, rows 'c' and 'C'. Master = `phoenix-slots/m` (427c899009), fix = `phoenix-slots/s1` (6b19e4375f). Full output in `red-master.out`, `green-fix.out`.

| query | master | fix | right answer |
|---|---|---|---|
| `ci_ai_field collate unicode = 'c'` (the report) | 2 | 1 | 1 |
| `'c' = ci_ai_field collate unicode` | 2 | 1 | 1 |
| `ci_ai_field collate unicode like 'c'` | 1 | 1 | 1 |
| `u_field = 'c'` / `'c' = u_field` (column declared UNICODE) | 2 / 2 | 1 / 1 | 1 |
| `u_field <> 'c'` | 0 | 1 | 1 |
| `is not distinct from 'c'` / `'c' is distinct from u_field` | 2 / 0 | 1 / 1 | 1 / 1 |
| `between 'c' and 'c'` / `'c' between u_field and u_field` | 2 / 2 | 1 / 1 | 1 |
| `in ('c')` / `in ('c', 'x')` | 2 / 2 | 1 / 1 | 1 |
| `= _utf8 'c'` (introducer) | 2 | 1 | 1 |
| `'c' starting with` / `like` / `similar to u_field` | 2 | 1 | 1 |
| `'c' containing u_field` | 2 | 2 | 2 - CONTAINING is case-insensitive by definition |
| `case u_field when 'c'`, `decode(u_field, 'c', 1)`, `nullif(u_field, 'c')` | 2 | 1 | 1 |
| `u_field \|\| '' = 'c'` | 2 | 1 | 1 |
| `'c' = 'C'` (two literals) | 1 | 1 | 1 (both CI_AI) |
| `u_field = 'c' collate unicode_ci_ai` (explicit) | 2 | 2 | 2 |
| `u_field = cast('c' as varchar(5) character set utf8)` | 2 | 2 | not a literal - see below |
| `'c' in (u_field, 'x')` | 2 | 2 | not covered - see below |
| `u_field = any (select 'c' from rdb$database)` | 2 | 2 | not a literal - see below |
| with an index on u_field: `=`, reversed, BETWEEN, IN | 1 | 1 | 1 (plan uses TAB_U on both) |

So with the fix the count is the same with and without the index, and matches the explicit collation.

Controls, `checks.sql` on both engines in five setups (`checks-diff.out`): UNICODE_CI_AI/UTF8, UNICODE_CI_AI with a NONE connection, with a WIN1252 connection, UNICODE default, plain UTF8. The only differences are in the reporter's setup and all are the bug going away (`u_field = 'c'` 2→1, `iif(u_field = 'c', ...)` on the 'C' row Y→N, a subquery count 0→1). Unchanged everywhere: CI_AI columns stay case-insensitive (2, also through their index), numeric and date literals still convert (`n = '1'`, `n between '1' and '1'`, `n in ('1','7')`, `d = '2020-01-01'`, `n like '1%'`, `'1' like n`), a text blob declared UNICODE (`b = 'c'`, 1), column-vs-column (2), and the `sqlda_display` description of `u_field = ?`, `? in ('a', u_field)`, `? like 'c%'` and a selected `'c' = u_field`.

Unit tests: `make run_tests` on s1 - "No errors detected" (3 suites).

## firebird-qa

New test red on master, green on the fix (`qa.sh run`, 2026-12-07):

```
lc-m (master 427c899009, port 3208):   tests/bugs/core_3928_test.py::test_1 FAILED
    - EQ_COLLATE_UNICODE 1 / + EQ_COLLATE_UNICODE 2  ... (10 lines differ, all 1 expected, 2 or 0 got)
litcoll-gate (fix 6b19e4375f, port 3205): tests/bugs/core_3928_test.py::test_1 PASSED
```

The master side ran on a private copy, `phoenix-engines/lc-m` (port 3208, copied from `phoenix-slots/m`, same build as m-gate), not on m-gate itself: another agent's suite was using m-gate and its server was being restarted under it.

Then every test that mentions collat / ci_ai / unicode_ci (`grep -rl -i -E 'collat|ci_ai|unicode_ci' tests --include='*_test.py'`, 172 files, runs `litcoll-collat-m` and `litcoll-collat-fix` in `~/projects/phoenix-qa-runs`), both engines at once:

| | master | fix |
|---|---|---|
| result | 6 failed, 164 passed, 4 deselected, 1 error | 5 failed, 165 passed, 4 deselected, 1 error |

Failures by name, both ways:
- Only on master: `core_3928` (the new test). Right: that's the bug.
- Only on the fix: none.
- On both (baseline, unrelated to this change): `core_2780`, `core_4731`, `gh_0310`, `gh_8057` (nbackup execution failed), `gh_9131`, and `gh_9353` (error in its init script).

I also diffed every saved isql output (`out/tests`) between the two runs. Apart from `core_3928`, the only differences are the run folder and engine paths in database names (`core_0800`, `core_2408`, `core_4137`, `core_4864`, `core_5220`, `gh_7749`, `gh_9072`). So no existing test changes result, including the ones that set a CI default collation (`gh_7924_1/2`, `core_1058(_addi)`, `gh_7749`, `core_5846`). Another agent's full-suite pair was running on the machine at the same time; that matters for timing tests, not for these.

Both engines stopped (`qa.sh stop litcoll-gate`, `qa.sh stop lc-m`); nothing of ours left listening on 3205/3208.

## What I checked in step 2

- **Every operator the path handles**: `= <> < > <= >= IS [NOT] DISTINCT BETWEEN`, both orders and all three BETWEEN operands, measured. `> < >= <=` don't tell the collations apart with 'c'/'C' (UNICODE sorts 'c' before 'C', so the counts come out the same), so they're covered by code, not by a count that changed.
- **Explicit COLLATE on the literal**: `CollateNode::pass1Collate` wraps it in a `CastNode`, so `nodeAs<LiteralNode>` doesn't match and it keeps its collation - measured (`'c' collate unicode` → 1, `'c' collate unicode_ci_ai` → 2).
- **Introducers**: `_utf8 'c'` is still a `LiteralNode`, so it takes the column's collation too (2→1). I think that's right - an introducer names a character set, not a collation, and the SQL standard treats every literal as "coercible" - but it's a choice to put in front of the developers.
- **Another character set**: left alone (the method returns when the charsets differ). With NONE or WIN1252 connections and the default WIN1252 collation the result was already right (1), because the column's collation id is higher. **Still wrong with the fix** (`othercs.sql`, `othercs.out`): a WIN1252 connection after `alter character set win1252 set default collation win_ptbr` (id 6) - `u_field = 'c'` is 2 on master and on the fix. Covering it means converting the literal to the column's charset at prepare time (a cast), which moves a "cannot transliterate" error from execute to prepare. I left it out.
- **Parameters, numbers, dates, blobs**: unchanged, measured above. Text blobs aren't `isText()`, so `blob_col = 'c'` is untouched (it was already right in this setup).
- **IN lists**: the list literals take the tested value's collation before the common type is derived, so `listDesc` and the `MAX` at BoolNodes.cpp ~1336 now agree with the arg. The reverse, `'c' in (u_field, 'x')`, is not covered: the list's common collation is itself a MAX of the items.
- **CASE**: simple CASE and DECODE fixed (DecodeNode); searched CASE, NULLIF and IIF already go through ComparativeBoolNode. `case 'c' when u_field` (literal as the test) is not covered.
- **LIKE / STARTING / CONTAINING / SIMILAR**: at runtime `stringBoolean()` uses the first operand's collation, so `u_field like 'c'` was already right; only literal-first forms (`'c' starting with u_field`) change. CONTAINING stays case-insensitive by definition. The LIKE→STARTING index rewrite copies the pattern's descriptor, which now has the field's collation - harmless, the key is built in the index's collation.
- **Not literals, left alone**: `CAST('c' AS VARCHAR(5) CHARACTER SET UTF8)` (gets the charset's default collation, derivation "implicit"), subquery columns (`= ANY (SELECT 'c' ...)`), PSQL variables declared without COLLATE (`declare p varchar(5)` in an execute block still finds 2 - it takes the database default). These are option (b) territory: the `MAX` rule in `INTL_compare`.
- **Style**: tabs, `const auto`, braces around the `for` bodies as the file does, comments say why. No `fb_assert` needed. No new includes.
- **Build**: Release only. A debug build wasn't needed for this (no lifetimes change) and wasn't run.

## What I'm unsure of

- **Whether the developers want the wider scope.** The smallest fix for the report is the four lines in `convertLiteralToOperand`. IN lists, CASE/DECODE and the pattern operators are there because, without them, `in ('c')` and `in ('c','x')`, or simple and searched CASE, would give different answers. Each is separable if they'd rather keep the first PR to `=`.
- **Introducers taking the column's collation** - see above.
- **Mutating the literal in place.** `setOperandCollation` changes the `LiteralNode` that `LiteralNode::dsqlPass` just created for this statement (it always makes a fresh node for text), rather than replacing it the way `MAKE_constant_from_literal` does. I didn't find a case where the same passed literal is shared between two comparisons, but a reviewer should check derived tables, GROUP BY matching (`dsqlMatch` compares `litDesc`) and the DECODE >254 split, which reuses the passed conditions.
- **Behaviour change for existing databases.** Databases with a CI/AI default collation that relied on `cs_column = 'x'` matching case-insensitively will now get the indexed plan's answer everywhere. That wants a release-notes line.
- **Released versions**: red on 3.0.14 and 5.0.4 for the core cases was measured by the needs pass earlier today (`needs/4263.md`); I didn't rerun `red.sql` on the Docker images. The firebird-qa test is marked `>=6.0` (its plan lines use 6.0 schema names, and the fix is master-only).
- No independent reviewer pass yet - that's the next step of the gate (`references/review.md` §4), along with metrics and Carbonah.

## Files here

`red.sql`, `checks.sql`, `othercs.sql`, `run.sh` (scripts); `red-master.out`, `green-fix.out`, `checks-diff.out`, `checks-fix.out`, `othercs.out` (outputs); `fix.diff`; `qa-script.sql` (the firebird-qa test's script, for running embedded).
