# CREATE TABLE after a failed CREATE TABLE crashes the engine (#4067)

**Upstream check (2026-12-05).** No upstream PR or issue covers the crash; #4067 (2012) is the same situation as it showed on 2.5 ("cannot create index RDB$PRIMARYn"), and dyemanov guessed on the issue that it needs AUTODDL OFF - that's right. `upstream/master` is `36fcb9c344`; this branch is cut from it, and the crash is there too (isql exit 139).

**Problem.** In one transaction (isql's `SET AUTODDL OFF`), a CREATE TABLE fails - unknown domain, duplicate column, record too big - and then a CREATE TABLE with the same name **crashes the engine** (SIGSEGV; embedded, so the client process goes with it). A RECREATE TABLE in the same place doesn't crash but silently leaves no table behind. ([red](create-table-retry/red-2026-12-05.md): 6 crashes and the lost table, 7 of 12.)

**Cause (crash report, then measured with temporary prints).**
- The crash is in `DPM_create_relation`, called from `CreateRelationNode::execute` with a null `jrd_rel` - `relation->getVersioned(tdbb, CacheFlag::NOCOMMIT)` returned nothing, which only an `fb_assert` checks.
- Before the fields are stored, the failing CREATE TABLE already makes a version in the metadata cache for the new relation id: storing the table's privileges (`grant.epp`, `MetadataCache::newVersion`) and its field rows (`vio.cpp`, `RelationPermanent::newVersion`) each tag it as modified by this transaction.
- The catch block only rolls that back when `relation` is set, which happens later. A failure before then leaves the version in the cache.
- The statement's savepoint undoes the RDB$RELATIONS row, so the next CREATE TABLE gets **the same relation id**, finds the leftover entry already "modified by this transaction", adds no version of its own, and gets null.

**Fix.** In `CreateRelationNode::execute`'s catch: if the failure came before `relation` was set, look up the new relation's id by name (its row is still visible there, before the savepoint is undone) and roll back that cache element (`Cached::Relation::rollback`), as the existing code does when `relation` is set. A failure in that lookup is swallowed so the original error still goes out.

**Proof.** [test.py](create-table-retry/test.py), one database per case through isql, then the table is used (two inserts of one id, the duplicate refused where there's a primary key, a count):
- the issue's record-too-big case, unknown domain, duplicate column, failing twice, another table created in between, RECREATE TABLE and a GTT after the failure
- controls: a failing foreign key (fails later, already cleaned up), a different name, AUTODDL on, a rollback in between, a plain create
- red 5/12 on master, [green 12/12](create-table-retry/green-2026-12-05.md)

**Not covered.** Checked with the fix build (measured): a failed CREATE VIEW, CREATE PROCEDURE, ALTER TABLE ADD and CREATE INDEX, each retried in the same transaction, don't crash - those failures come while the statement is compiled, before any metadata is stored. Other DDL that fails *after* storing rows but before its own `newVersion` could leave the same kind of leftover; that's a theory, not checked across every DDL node.

**Branch.** `fix/create-table-retry` (`531065b604`), PR text in [PR.md](create-table-retry/PR.md), not posted.
