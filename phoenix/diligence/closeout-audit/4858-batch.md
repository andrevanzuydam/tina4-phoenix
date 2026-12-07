# Close-out audit: 4858, 5011 (a6, 2026-12-07)

Both are Pavel Zotov regressions from the 3.0 alpha/beta days, and each is the same bug as a later issue that was fixed and closed with a firebird-qa test. Our comments say "fixed" without naming the commit or the duplicate. The claims stand, but the comments should name both.

Re-run on master engine (phoenix-slots/m, embedded isql, macOS arm64), 2026-12-07: both reporter scripts green, plus the DSQL `update ... returning rdb$db_key` from CORE-4774 and the recursive sample from the CORE-5667 test.

## #4858 [CORE4540] UPDATE ... RETURNING RDB$DB_KEY needs a table alias (PSQL)

**Verdict: HOLDS**

- **Fixing commit:** `94e9cc985f` (asfernandes, 2015-04-27) "Fixed CORE-4774 - Table aliasing is unnecessary required when doing UPDATE ... RETURNING RDB$ pseudo-columns". `RecordKeyNode::dsqlPass` (src/dsql/ExprNodes.cpp) skips system contexts (the OLD/NEW contexts of UPDATE) when looking for the relation of an unqualified RDB$DB_KEY, so "Ambiguous field name between table T and table T and table T" goes away. The code is still on master (line ~10240, now `(ctx_flags & (CTX_system | CTX_returning)) == CTX_system`). Found via `--grep CORE-4774` after the QA suite turned up core_4774; `--grep CORE-4540` / `4858` find nothing.
- **Duplicate:** #5073 [CORE4774], same reporter, same error text, DSQL instead of PSQL; closed COMPLETED 2015-05-28. The fix is in DSQL compilation, which PSQL bodies go through, so one fix covers both.
- **Reporter's path:** matches. isql, the reporter's table and procedure verbatim, no parameters from a driver (PSQL input params only). Embedded vs his remote Linux server doesn't matter for a compile-time name-resolution error.
- **Question answered:** yes. The complaint is that the procedure fails to compile without the alias; ours compiles and returns the 8-byte key.
- **Red before green:** not done; would need a 3.0 build from before 2015-04-27. The commit diff and the identical error in #5073 make up for it.
- **firebird-qa:** bugs/core_4774_test.py covers the DSQL form (`set planonly`, insert/delete/update returning rdb$db_key). Nothing covers the PSQL `returning ... into` form. A small optional addition: compile the #4858 procedure and select from it, expecting ID 1, NEW_Z 15, length 8.
- **Comment follow-up (optional):** add "fixed by 94e9cc985f (CORE-4774, #5073)" so the issue links to its duplicate.

## #5011 [CORE4703] CTE "cyclic dependencies" when the final alias matches an earlier CTE name

**Verdict: HOLDS**

- **Fixing commit:** `b9c1f9fee1` (hvlad, 2017-11-30) "Fixed bug CORE-5667 : Regression in 3.0+: message CTE 'X' has cyclic dependencies...". It makes `with_list` in src/dsql/parse.y left-recursive (`with_list ',' with_item`), so the CTEs get added in order and the outer `as x` alias no longer gets mixed up with CTE x. Still on master (parse.y:6940). `--grep CORE-4703` / `5011` find nothing; found through the QA test.
- **Duplicate:** #5933 [CORE5667] has the same title and the same query; closed COMPLETED 2017-12-12.
- **Reporter's path:** matches. isql, his query verbatim. His box was Windows, but this is a parser bug, so the platform doesn't matter.
- **Question answered:** yes. The complaint is the error on that exact query; it now returns I = 1. The extra recursive sample in the CORE-5667 test also passes here (A 0, A 1).
- **Red before green:** not done; the QA notes say it was confirmed red on 3.0.3.32827 and green on 6.0.0.2002 / 5.0.5 / 4.0.8 / 3.0.14.
- **firebird-qa:** already exists. bugs/core_5667_test.py runs this exact query (with a user table in place of RDB$DATABASE). No new test needed.
- **Comment follow-up (optional):** add "fixed by b9c1f9fee1 (CORE-5667, #5933); covered by firebird-qa bugs/core_5667_test.py", so the maintainer can close it as a duplicate.
