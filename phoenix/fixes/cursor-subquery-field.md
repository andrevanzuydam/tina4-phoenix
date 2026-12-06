# A cursor field computed by a subquery can be read only once (#5646)

**Upstream check (2026-12-06).** No upstream PR covers it. #5646 (2016): dyemanov agreed it's a bug; asfernandes thought it needs a new BLR verb, because a cursor field is evaluated again at each use and the subquery's contexts can't be recompiled. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** `for select t.id, (select t.id + 1 from rdb$database) as id_1 from test t as cursor c do ...` compiles while `c.id_1` is read once. Read it twice, in two IFs or in one expression, and the procedure or block fails: "invalid request BLR at offset N - context already in use". The same for a declared cursor (`declare c cursor for ...`).

**Cause (read in source, BLR dumped).** A cursor's FOR SELECT doesn't carry its computed columns; `DerivedFieldNode::genBlr` generates the value at each `c.id_1`. For a subquery that means `blr_rse` with the same context number for RDB$DATABASE each time, and the engine refuses a context declared twice. A derived table doesn't hit it: its columns go through a UNION map once.

**Fix.** Before generating the value, `DerivedFieldNode::genBlr` gives the contexts declared by its subqueries new numbers (`contextNumber++`), down the FROM: tables, procedures, joins, derived tables, aggregates and their window maps, UNION branches and the union's own map context. Fields share the `dsql_ctx`, so every reference follows. Contexts the value only refers to (the cursor's own table, also through RDB$DB_KEY) keep their number. Each use still evaluates the subquery, as it does today for the first use.

**Proof.** [test.py](cursor-subquery-field/test.py), one database through isql:
- the issue's procedure; a field read two and three times, in IFs, in a declared cursor, in a positioned UPDATE
- subqueries with an aggregate, a UNION, a window function, a nested subquery, a procedure, a derived table; two subquery fields; a GROUP BY cursor whose subquery reads the group; RDB$DB_KEY beside the subquery
- unchanged: plain cursor fields, derived tables, LATERAL
- red 4/20 on upstream `36fcb9c344`, [green 20/20](cursor-subquery-field/green-2026-12-06.md)
- firebird-qa: the 182 tests with cursors, LATERAL, CURRENT OF or derived tables fail the same 7 as master. A first version also renumbered sources an expression only points to (`a.rdb$db_key` keeps `a`'s source): core_4379, core_4528, core_4530, core_4809, core_6314 and two more failed with "context not defined"; the walk now starts only at a subquery's FROM.

**Not covered.** A recursive CTE inside such a subquery still gives "context already in use": its union shares one number across several contexts and clears a flag on its first generation. The test checks it fails as before. Each extra use takes new context numbers, so very many uses of a large subquery can reach the 255-context limit.

**Branch.** `fix/cursor-subquery-field` (`1f58ef4a62`), PR text in [PR.md](cursor-subquery-field/PR.md), not posted.
