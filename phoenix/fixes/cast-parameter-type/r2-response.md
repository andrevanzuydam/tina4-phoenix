# Answer to review r2 - in `b491e8d764`

| Finding | What was done | Evidence |
|---|---|---|
| should-fix: CASE without ELSE (or ELSE NULL) inside a CAST still describes the parameter as SQL_NULL | **Left as it is, named in the PR under "Not covered".** These statements prepare on master, so typing the parameter would change how a statement that prepares today is described - the one thing this fix promises not to do. It's a choice for the maintainers: on master only NULL can be passed there, so a LONG would only widen what works. Pinned in `sweep.sql` section 2 (`case when id = 1 then ? end`, `else null`) as unchanged. | `sweep.sql`: both `same` on master and the fix |
| nit: QA test NOTES | NOTES name base `991799369b`, no fork branch; two cases added that must keep master's types (a typed CASE branch, a named parameter with a later use). firebird-qa fork `fix/core-5478-test` `62ab937e`. | step 3 |
| nit: NOT NULL domain through CASE | Same as a comparison on master (`nn = case when 1 = 1 then ? else ? end` is Nullable there too); the lambda is master's own three lines for a direct parameter, where NOT NULL does survive. No change. | measured r1 |
| nit: named parameters left out for the whole statement | Kept, named in the PR. | - |
| nit: siblings still failing | Out of scope, named in the PR (COALESCE is issue 6432's question). | - |
| nit: comment length, blank line, lambda braces | Comment cut to four lines, blank line gone, braces like `makeZoneDesc`. No change in behaviour. | `sweep-all.sh` on `b491e8d764`: 0 changed in every run ([sweep-all-b491e8d764.txt](sweep-all-b491e8d764.txt)) |
