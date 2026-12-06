# isql's per-table statistics garble a declared local temporary table (#9103)

**Upstream check (2026-12-06).** No upstream PR mentions #9103; no comments. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** `set per_tab on` and an EXECUTE BLOCK with `declare temporary table x_t`: its row reads `6        1                   1  |` - the counters written over the name column. Measured: only when that table is the first row; after a named table the row happens to line up.

**Cause (read in source).** `PerTableStats::getStats` writes each counter at `lenName + 1 + ...`. `lenName` is set only when the relation's name is found; a declared table isn't in RDB$RELATIONS, the id is printed instead and `lenName` keeps the previous row's value - or none at all for the first row.

**Fix.** The id row sets `lenName` to the column width, and it starts at that width.

**Proof.** [test.py](isql-pertable-unnamed/test.py) reads the row's columns:
- the declared table alone: Natural 1, Insert 1 under their headings
- unchanged: after a named table, and the named table's own row
- [red 2/3](isql-pertable-unnamed/red-2026-12-06.md) on master `9ee1900666`, [green 3/3](isql-pertable-unnamed/green-2026-12-06.md)
- firebird-qa: per-table statistics subset, see PRS.md

**Branch.** `fix/isql-pertable-unnamed` (`f5e4793f6e`), PR text in [PR.md](isql-pertable-unnamed/PR.md), not posted.
