# Problems found along the way, not reported upstream

Each one is noted against the fix where it turned up, so it can be raised with that PR. Nothing here is posted.

| Found while | Problem | Evidence | With which PR |
|---|---|---|---|
| #5509 `fix/bin-shift-width` | BIN_SHL_ROT and BIN_SHR_ROT are in the function table (`SysFunction.cpp`) but not in the parser: SQL gets "Function unknown". Their code takes the count modulo `sizeof(SINT64)` = 8, not 64, so they would rotate wrong if anyone exposed them. | measured: `select bin_shl_rot(1, 1)` - Function unknown; read in source: `rotshift = shift % sizeof(SINT64)` | #5509 - one line in the PR; dead code or a missing feature is for the maintainers to say |
| #5646 `fix/cursor-subquery-field` | A recursive CTE inside a cursor field's subquery, read twice, still fails with "context already in use": a recursive union shares one context number across several contexts and `UnionSourceNode::genBlr` clears `CTX_recursive` on its first generation. | measured: test case `recursive-cte-subquery` | #5646 - stated as not covered |
