# Close-out audit, batch a2: 2251 1625 1916 2243 2084 2149

Audited 2026-12-07 against whats-needed "Before saying this can be closed" and references/firebird.md.
Engine: master `427c899009` (6.0.0.2550), slot m, embedded isql, plus one Python-driver prepare for #1625. Scratch: `/private/tmp/claude-501/s/708443145185/scratchpad/audit-a2/`. No old build was run, so the "red before" evidence is code reading only. firebird-qa searched for gh_<n>, core_<m> and `ISSUE:`/`JIRA:` headers.

| Issue | Verdict | Commit |
|---|---|---|
| #2251 (CORE-1821) | HOLDS-NEEDS-TEST | 828c4017be (+ 9b8171d5c1) |
| #1625 (CORE-1200) | HOLDS | e54682efa0 (CORE-1343, #1762) |
| #1916 (CORE-1502) | WRONG | - (ac0f122511 only turned the bugcheck into an error) |
| #2243 (CORE-1813) | HOLDS | c27550a6bc (CORE-3547, #3903) |
| #2084 (CORE-1659) | WEAK | - (candidates 8e81bd6fc3, 1d7038499a) |
| #2149 (CORE-1725) | HOLDS | fea7c61d97 (3.0: a74130019a) |

---

## #2251 - "Data type unknown" for `?` in a searched CASE in UPDATE SET - HOLDS-NEEDS-TEST

**Fixing commit:** `828c4017be` (asfernandes, 2011-02-13, 3.0 dev), "Refactored searched CASE". It turned searched CASE into a chain of `ValueIfNode`s. `ValueIfNode::setParameterType` (added in `9b8171d5c1`, 2010-09-20, "Refactor nod_value_if", which first applied only to IIF) passes the target's type down to both THEN and ELSE. In 2.1 and 2.5, `set_parameter_type` in pass1.cpp had no case for `nod_searched_case`, so `SET acl = CASE ... THEN ? ELSE ? END` couldn't type its parameters. Code reading says it's still red in 2.5 and fixed in 3.0. No old build was run.
**Path:** the reporter's error comes at prepare time (OLE DB, `0x80040E14`). Our check `c-2251` in `phoenix/fixes/parameter-types-in-expressions/test.py` prepares through the Python driver and reads the types the server describes. That's the same path: the driver doesn't set parameter types at prepare, so it can't hide this one. The statement shape (`id in (1, 2)`, two `?`, a text blob target) matches the report.
**Question:** answered. Adriano's framing is that the CASE can't take its type from the SET target, and the check reads both parameters back as BLOB.
**Small inaccuracy in our comment:** it says "SuperServer", but test.py opens its databases with the embedded engine. Worth correcting if we comment again.
**Follow-up (not a correction):** name `828c4017be`.
**firebird-qa test:** none exists (core_2251_test.py is a different issue, #2677). Python test: `recreate table t (id int, b blob sub_type text)`, prepare `update t set b = case when id in (1, 2) then ? else ? end`, assert both input parameters are BLOB sub_type text, then execute with two strings and read them back.

## #1625 - Subquery as the operand of a simple CASE: "context already in use" - HOLDS

**Fixing commit:** `e54682efa0` (asfernandes, 2008-08-21, 2.5), "Fixed CORE-1343 - Bug with a simple case and a subquery", plus the regression follow-up `9150e6f4f2` (2008-09-01). In 2.1, `gen_simple_case` emitted the CASE operand again for every WHEN (`blr_value_if`/`blr_eql` per branch). A subquery operand therefore put its context into the BLR twice, which is exactly "context already in use (BLR error)". The fix moved the operand into a hidden variable. 3.0 later replaced that with `blr_decode` (`bf77761d84`). #1625 is a duplicate of #1762 (CORE-1343, closed).
**Path:** our triage put literals in place of the parameters, which was a different path from the report. The bug is the subquery operand, not the parameters. I re-ran the reporter's query with all eight `?` through the Python driver (prepare, then execute) on master, and it prepares and returns both rows. Parameters don't touch the context duplication, so the driver can't hide it.
**Question:** answered. The reporter's later point that his aliased version fails too has the same cause and the same fix.
**Follow-up (not a correction):** our comment said "can't reproduce". It should name `e54682efa0` and point at #1762 as the duplicate.
**firebird-qa test:** already covered by `tests/bugs/core_1343_test.py`, which runs a simple CASE with a subquery operand.

## #1916 - Index on UTF8 UNICODE column with U+FDFA - WRONG

**Fixing commit:** none for the complaint. `ac0f122511` (asfernandes, 2006-12-01, "Fixed CORE-997") replaced `BUGCHECK(174)` ("index key too big") in `IDX_create_index` with an ordinary `isc_key_too_big` error. That explains the reporter's "does not appear in 2.1b1": the consistency check is gone. The limit Adriano described is still there. `Utf16Collation::keyLength` is still `(len / 4) * 6`, unchanged since 2.0. ICU returns about 55 bytes for U+FDFA, and the bulk index build checks each key against that declared length (`idx.cpp`, `key->key_length > m_creation->key_length` gives `idx_e_keytoobig`).
**Path:** this is where we went wrong. The reporter loaded the data **first** and then ran `CREATE INDEX`, which takes the bulk-build path. Our script created the index **first** and then inserted, which takes the per-insert path. That path computes the key into a bigger buffer and only checks it against the page's key limit, so it accepts the row.
**Re-run on master `427c899009`, reporter's order** (`1916min.sql`): one row `_utf8 x'EFB7BA'` in `varchar(6) character set utf8 collate unicode`, then `create index`:
```
-CREATE INDEX "PUBLIC"."T2_A" failed
-Implementation limit exceeded
-key size exceeds implementation restriction for index "PUBLIC"."T2_A"
-Problematic key value is ("A" = 'ﷺ')
```
The same value, with the index created first, goes in (T1_ROWS 1). The whole 63,457-row load in the reporter's order (`1916b.sql`) fails the same way. So the index still can't be built on that data, and the two paths now disagree. A table filled through an existing index can't have that index rebuilt (backup/restore, `alter index ... active`) once a U+FDFA is in it.
**Question:** not answered. We replayed the load through the other path.
**Draft correction:**
> I was wrong to say this can be closed. My test created the index before inserting the data. The report creates it after, and on master (6.0.0.2550) a single U+FDFA in a `VARCHAR(6) CHARACTER SET UTF8 COLLATE UNICODE` column still makes `CREATE INDEX` fail. It's now "key size exceeds implementation restriction" rather than the consistency check, while inserting the same value into an already-indexed column works, so the key-length limit Adriano described is still there.
>
> Prepared with help from Claude (AI); I reviewed it.

**firebird-qa test (to pin current behaviour or a fix):** isql_act. Create the column, insert `_utf8 x'EFB7BA'`, commit, `create index`. Today it expects the 54000 key-size error. Also check that an index created first, then `alter index inactive`/`active` after the insert, behaves the same.

## #2243 - DOUBLE PRECISION -0e0 vs 0e0 in indices - HOLDS

**Fixing commit:** `c27550a6bc` (dimitr, 2011-07-07, "Fixed CORE-3547: Floating-point negative zero doesn't match positive zero in the index"), with `52cfec0f2b` (big-endian part) and the front-port `eb546d94ba`. `compress()` in btr.cpp now has `if (temp.temp_double == 0) temp.temp_double = 0;` with a comment citing CORE-3547, so -0 and +0 produce the same key. #2243 is a duplicate of #3903 (CORE-3547).
**Path:** isql, as in the report. The report gets -0 from `0/(-1)` in dialect 1 or from `cast(0 as double precision)/cast(-1 as double precision)`. Our script uses the second form in dialect 3. The fix is in key compression and doesn't depend on dialect or on how the -0 was produced. Our script covers both of the report's anomalies: index equality/range both ways round, and the unique index refusing the second zero.
**Question:** answered.
**Follow-up (not a correction):** name `c27550a6bc` and #3903 as the duplicate.
**firebird-qa test:** already covered by `tests/bugs/core_3547_test.py` (float and double, PK refuses `-0e0` next to `0e0`).

## #2084 - Error position inside a derived table - WEAK

**Fixing commit:** not found. Searched: `--grep` for CORE-1659 on all branches; "position"/"derived" in dsql commit messages 2007-2009 on B2_1, B2_5 and master; `-S lines_bk` and `-S setNodeLineColumn` on the parser files. In 2.1 and 2.5, nodes took their line/column from the lexer's last-token backup (`lex.lines_bk`, `last_token_bk`) when the node was made. A derived table inside a JOIN is parsed with btyacc backtracking, so the actions replay after the lexer has moved on, which would explain line 6 col 29. Two candidates changed this:
- `029d0e89a8` (asfernandes, 2011-03-07): "Replace parser hacks by correct btyacc's token position handling", but `make_node` still used `lex.lines_bk` after it;
- `8e81bd6fc3` (dyemanov, 2016-04-06): "This should fix CORE-5183: line/column numbering may be twisted if alias.name syntax is used". The report's query uses `alias.name` throughout (`rf.rdb$relation_name`, `r1.rdb$relation_name`), so this is a real candidate too. Found late by `-G` on Parser.h;
- `1d7038499a` (asfernandes, 2020-08-09, CORE-6385, backported to 3.0 as `dfcb0ba1a4` in 2021-01): nodes take the position of the first token of their own rule (`YYPOSNARG(1)`) instead of the current lookahead.

**Path:** isql, the reporter's own query. Our output gives line 4, column 8, as the reporter asked.
**Question:** answered on master, but no commit is tied to it.
**What would settle it:** run the report's query in isql on 3.0.6 or 4.0.0 Beta 2 (before Aug 2020) and on 3.0.7 or 4.0.0 (after). Red then green across that pair brackets `1d7038499a`. If 3.0.0 is red and 3.0.1 is green, `8e81bd6fc3` (CORE-5183) is the fix. If 3.0.0 is already green, the fix is in the 2011 parser work. firebirdsql/firebird Docker images cover these versions.
**firebird-qa test:** none exists. isql_act running the report's statement on an empty db and expecting `-At line 4, column 8`, plus the select-list and EXISTS variants from our script.

## #2149 - Restore with -i when PSQL has an explicit PLAN - HOLDS

**Fixing commit:** `fea7c61d97` (dyemanov, 2019-01-17, "Attempted to fix CORE-2440, CORE-5118 and CORE-5900 together"), 3.0 backport `a74130019a`. For gbak attachments, `check_indices` in opt.cpp no longer raises "index cannot be used in the specified plan", and `par_plan` treats deferred-active indices as a warning. This matches pavel-zotov's QA bracket (fixed between 17 Dec 2018 and 23 Jan 2019), and the firebird-qa test header names the same commits.
**Path:** gbak backup then `gbak -c -i`, the same tool and switch as the report (`-r -i`), embedded rather than server. That doesn't matter here because the check is keyed on the attachment being gbak. We used a procedure and a trigger with explicit plans, as described.
**Question:** answered. The restore completes, the PSQL objects are there, and the indices are inactive.
**Follow-up (not a correction):** our comment could name `fea7c61d97` and `tests/bugs/core_1725_test.py`, which makes the closure easy for the maintainers.
**firebird-qa test:** already exists: `tests/bugs/core_1725_test.py` (trigger, view, procedure, function and package with explicit plans; restore with `-i`).
