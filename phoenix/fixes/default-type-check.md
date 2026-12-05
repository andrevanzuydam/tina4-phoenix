# DEFAULT values aren't checked against their type (#1497, dup #4455)

**Problem.** A constant DEFAULT is stored as written and converted only when an INSERT or a call uses it. `create table q (d date default '')` succeeds, then every insert that leaves `d` out fails with "conversion error from string". The same holds for domains (`smallint default 'foo'`, #4455), `ALTER ... SET DEFAULT`, and procedure and function parameters. Measured on master `9ee1900666`: 18 bad defaults, all accepted ([red](default-type-check/red-2026-12-05.md)).

**Fix.** `checkDefaultValue()` in `DdlNodes.epp` converts a literal (or a negated one) into a scratch buffer of the target descriptor with `MOV_move`, so the DDL raises the error the insert would have. Called from `RelationNode::defineDefault()` (CREATE TABLE, ADD, ALTER COLUMN SET DEFAULT), `CreateDomainNode`, `AlterDomainNode` (after any TYPE change in the same statement) and both parameter loops in `CreateAlterFunctionNode`/`CreateAlterProcedureNode::dsqlPass`. Context variables, blobs and arrays aren't checked.

**Proof.** [test.py](default-type-check/test.py): 49 statements, red 18 on master, [green 49/49](default-type-check/green-2026-12-05.md). A backup with bad defaults restores on the fix ([restore check](default-type-check/gbak-2026-12-05.md)). Unit tests pass. firebird-qa and fork CI: see PRS.md.

**Branch.** `fix/default-type-check` (`74f9a299db`, then `f353324c16` - text-held numeric literals; see [QA notes](default-type-check/qa-2026-12-05.md)), PR text in [PR.md](default-type-check/PR.md), not posted.
