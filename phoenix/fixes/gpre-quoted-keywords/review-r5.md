# Review r5 - gpre quoted keywords (issue 791)

Fresh independent reviewer, 2026-12-09, given only the diff at `329910c90d`, the issue, `test.sh`, `epp-sweep.sh` and `core_0445_test.py`. About 60 probes of its own across dialects 1, 2, 3 and no switch, each preprocessed, compiled and run. Work files in the session scratchpad, not kept.

**Verdict: merge after fixes** - no blocker. Dialect 1 byte-identical everywhere; in dialects 2/3 every difference is master erroring or storing a wrong value and the fix giving the right one.

Newly found fixed: quoted keyword aliases in subqueries, `INSERT ... SELECT` and `DECLARE CURSOR ... FOR UPDATE`; `ORDER BY "COUNT"`; `CAST('COUNT' AS ...)`, `'DATE' || 'USER'`, an IN list; `_ASCII 'USER'` (master silently compared with CURRENT_USER); `CASE WHEN S = 'USER' THEN 'END' ELSE 'CASE' END` (master took the wrong branch); C strings `"END_FOR"`, `"EXEC"`, `"SQL"` and chars `';' '}' ':' ','`.

| # | Class | Where | Finding |
|---|---|---|---|
| I1 | should-fix (scope) | `sql.cpp:2620`, `4536`, `par.cpp:1172`, `2232` | Where gpre checks a new name isn't taken, the keyword head still counts: `UPDATE T "ORDER"`, `DELETE FROM T "ORDER"`, `PREPARE "COUNT"`, GDML `FOR "ORDER" IN T` fail as on master. Fix them or list them. |
| I2 | should-fix (state it) | - | `GROUP BY "ORDER" HAVING "ORDER" = 13`: master errors, the fix only warns and writes C that doesn't compile. The cause is older (also unquoted). |
| I3 | tests | `test.sh` | Add I1 as known, subquery alias, ORDER BY quoted column, IN list, CASE, `_ASCII 'USER'`, C chars inside FOR, controls for procedure, generator, BASED_ON, RESERVING. |
| I4 | nit | `core_0445_test.py:101` | DSN with empty host and a port gives `/port:path`. Check with the qa maintainer that a new `core_0445` file is wanted rather than `gh_791`. |
| I5 | nit | `gpre.cpp:2205-2207` | "#791" reads like an old InterBase bug number in gpre; columns mostly don't resolve through homonyms. |
| I6 | nit | `sqe.cpp:272` | `tok_keyword != KW_none` reads closer to the comment. |
