# Answer to review r9 - PR.md and `sweep.sql` (no code change; tip stays `fafeca95ab`)

| Finding | What was done |
|---|---|
| should-fix: TRIM and concatenation | "Not covered" now says why: some functions make a type of their own from an unknown argument (TRIM, concatenation, SUBSTRING), so the CAST finds a typed source; `cast(trim(?) ...)` and `cast(? \|\| ? ...)` still fail although a comparison types them today. |
| should-fix: full reach | The summary names it: a CASE, IIF or DECODE whose results are parameters, or a function such as UPPER around one. |
| nit: EXECUTE PROCEDURE, CALL | `sweep.sql` section 0: EXECUTE PROCEDURE, CALL and a selectable procedure - the three with a CAST around IIF/CASE newly work, the direct `cast(? as integer)` one is `same`. `compare.py` and `compare2.py` now split on `execute procedure` and `call`. r9's scripts are in `sweep-all.sh`. |
| nit: placement, `isEmpty` | Kept (r6 answer); `isEmpty()` reads as the condition it is. |
| nit: NOT NULL reason | One clause in the PR: the CASE has already touched its parameters, so the CAST's type is merged with an unknown one. |
