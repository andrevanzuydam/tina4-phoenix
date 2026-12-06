# Problems found along the way, not reported upstream

Each one is noted against the fix where it turned up, so it can be raised with that PR. Nothing here is posted.

| Found while | Problem | Evidence | With which PR |
|---|---|---|---|
| #5509 `fix/bin-shift-width` | BIN_SHL_ROT and BIN_SHR_ROT are in the function table (`SysFunction.cpp`) but not in the parser: SQL gets "Function unknown". Their code takes the count modulo `sizeof(SINT64)` = 8, not 64, so they would rotate wrong if anyone exposed them. | measured: `select bin_shl_rot(1, 1)` - Function unknown; read in source: `rotshift = shift % sizeof(SINT64)` | #5509 - one line in the PR; dead code or a missing feature is for the maintainers to say |
| #5646 `fix/cursor-subquery-field` | A recursive CTE inside a cursor field's subquery, read twice, still fails with "context already in use": a recursive union shares one context number across several contexts and `UnionSourceNode::genBlr` clears `CTX_recursive` on its first generation. | measured: test case `recursive-cte-subquery` | #5646 - stated as not covered |
| #2667 `fix/derived-volatile-column` | Inside a UNION (or a derived table DSQL wraps in one), a WHERE on a column made of GEN_ID, RAND or GEN_UUID is copied into the branch with the expression, so the row is tested on one evaluation and returns another: `where f > 0` calls GEN_ID twice per row. | measured on upstream `36fcb9c344`: `select f, f, gen_id(g, 0) from (select gen_id(g, 1) f, (select 1 from rdb$database) s from rdb$database) where f > 0` gives 3, 3, 3 after one row | #2667 - fixed in the same branch (`genDeliverUnmapped` skips non-deterministic values) |
| #2667 `fix/derived-volatile-column` | A view's column made of GEN_ID changes at each reference, as derived tables did: `create view v as select gen_id(g, 1) f from rdb$database; select f, f from v` gives 4, 3. Views are expanded by the engine, so the DSQL wrap doesn't reach them. | measured on upstream and on the fix | #2667 - stated as not covered |
| #2667 `fix/derived-volatile-column` | Stored functions and UDFs that aren't DETERMINISTIC in a derived table's select list are still called once per reference. | read in source; not wrapped on purpose (join ordering) | #2667 - stated as not covered |
| #2752 (fixed on master) | The COMMIT that fails after `alter trigger v1_bu inactive` reports "attempted update of read-only column <unknown>" - the column name is lost. | measured on master `9ee1900666` | #2752 close-out |

