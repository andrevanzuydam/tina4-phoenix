# A derived table column made of GEN_ID changes at each reference (#2667)

**Upstream check (2026-12-06).** No upstream PR covers it. #2667 (2009) was closed as Won't Fix and reopened by asfernandes, who quoted SQL:2008 7.12: a derived table's column is evaluated once per row into a table the outer query reads. hvlad and AlexPeshkoff asked whether the standard requires it; nobody replied after. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** `select f, f from (select gen_id(g, 1) as f from rdb$database)` gives 2 and 1. The same for NEXT VALUE FOR, RAND() and GEN_UUID(), and for a CTE. Worse, a WHERE on such a column tests another value than the one returned: `select f from (select gen_id(g, 1) f from t) where mod(f, 2) = 0` over 3 rows returns 3 and 5, both odd.

**Cause (read in source, BLR dumped).** DSQL merges a simple derived table into the outer query, and `DerivedFieldNode::genBlr` generates the column's expression at each reference. For a derived table with a subquery in its select list DSQL already wraps it in a one-branch UNION ALL, so the column is computed once into the union's map (AB, 2005). Inside that UNION, `genDeliverUnmapped` still copies a WHERE on the column into the branch with the expression in place of the field, so `where f > 0` calls GEN_ID once more.

**Fix.**
- `pass1.cpp`: the derived table is also wrapped in the UNION ALL when its select list holds a value that changes at each evaluation: GEN_ID, NEXT VALUE FOR, or a system function not marked deterministic (RAND, GEN_UUID, RDB$GET_TRANSACTION_CN, RSA_PRIVATE, RSA_PUBLIC). Deterministic derived tables are merged as before.
- `RecordSourceNodes.cpp`: `genDeliverUnmapped` doesn't deliver a conjunct whose mapped value isn't `deterministic()`. The conjunct is still checked above the union on the mapped value. Conditions on deterministic columns of the same derived table are still delivered and use their indices.

**Proof.** [test.py](derived-volatile-column/test.py), one database through isql:
- the issue's queries, `f, f + 1` both orders, NEXT VALUE FOR, RAND, GEN_UUID, inside an expression, per row, a CTE, a join
- one GEN_ID call per row, also with a WHERE on the column; `mod(f, 2) = 0` returns the even value
- a derived table that also has a subquery (already wrapped) now calls GEN_ID once with a WHERE
- unchanged: deterministic columns and functions, CURRENT_TIMESTAMP; the index on a deterministic column beside GEN_ID is still used
- red 6/19 on upstream `36fcb9c344`, [green 19/19](derived-volatile-column/green-2026-12-06.md)
- firebird-qa: the 573 tests with GEN_ID, NEXT VALUE, RAND, GEN_UUID, UNION or HAVING fail the same 22 as master (core_5210 and core_3095 left out: the macOS driver segfault)

**Also fixes** [#6061](https://github.com/FirebirdSQL/firebird/issues/6061) (2018, same shape: `select * from (select gen_id(g, 1) genvalue from t) where mod(genvalue, 2) = 0` returned 3, 5, 7...; measured 2, 4, 6, 8, 10 on the fix).

**Not covered.** Stored functions and UDFs not declared DETERMINISTIC are left as they are: most functions don't declare it, and wrapping every derived table that calls one would keep it out of join ordering. A view's column made of GEN_ID still changes at each reference (the engine expands views, not DSQL) - noted in [UNREPORTED.md](../triage/UNREPORTED.md).

**Branch.** `fix/derived-volatile-column` (`c1bfca6a22`), PR text in [PR.md](derived-volatile-column/PR.md), not posted.
