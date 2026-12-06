# Named parameters don't work in EXECUTE STATEMENT ('CALL ...') (#7825)

**Upstream check (2026-12-06).** No upstream PR; asfernandes said #9204 (named parameters) should fix it - that's our base `36fcb9c344`, and it's still there.

**Problem.** `execute statement ('call sp(:a, :b, ?, ?)') (a := 1, b := 2) into c, d` fails: "Column unknown A". The same with EXECUTE PROCEDURE works.

**Cause (read in source).** `ExtDS::Statement::preprocess` rewrites `:name` to `?` only after INSERT, UPDATE, DELETE, MERGE, SELECT, WITH, EXECUTE PROCEDURE and EXECUTE BLOCK; CALL, new in 6.0, is passed as is.

**Fix.** CALL joins the list. Inputs given as `:name` become `?` and are bound by name; output arguments are written `?` as before. asfernandes's concern - `:name` makes no sense for an output - ends in a clean error: "Input parameter 'C' is not used in SQL query text".

**Proof.** [test.py](es-preparse-call/test.py):
- CALL with named inputs, with named arguments (`in_a => :a`), names swapped, a procedure without outputs, a `':bb:'` string literal left alone
- unchanged: positional CALL, EXECUTE PROCEDURE with names; named markers in output positions refused
- [red 3/8](es-preparse-call/red-2026-12-06.md) on master `9ee1900666`, [green 8/8](es-preparse-call/green-2026-12-06.md)
- firebird-qa: the 227 ES / RDB$ERROR tests (216 run) fail the same as master plus core_2140 (base drift from 36fcb9c344)

**Branch.** `fix/es-preparse-call` (`0f92209982`), PR text in [PR.md](es-preparse-call/PR.md), not posted.
