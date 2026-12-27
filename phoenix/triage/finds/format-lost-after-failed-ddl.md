# ALTER COLUMN TYPE commits without a new format when a later DDL in the transaction fails (6.0)

Found 2026-12-27 by the close-list recheck (5240's part B). Not reported upstream, not bisected. Nothing posted.

- **Script:** [recheck/new/format-lost.sql](../recheck/new/format-lost.sql), output [format-lost.out](../recheck/new/format-lost.out) (`old-red.sh`, embedded).
- **Steps:** `set autoddl off`; `alter table t alter s type varchar(20)`; a DDL on the same table that fails (`create unique index` over duplicates); `commit`.
- **Master `1e3faa8d16`, measured:** the CREATE INDEX fails at the statement, the COMMIT succeeds. RDB$FIELDS says VARCHAR(20) (80 bytes, UTF8), RDB$RELATIONS.RDB$FORMAT stays 1, and a 15-character insert is refused "expected length 10, actual 15", also from a new attachment. The system tables and the record format disagree.
- **5.0.4, 4.0.7, 3.0.14, measured:** the index fails at the COMMIT, the transaction rolls back, the column stays VARCHAR(10) (40 bytes), format 1. Consistent.
- **Also triggers it** (agent's measurement, not rerun by me): CREATE INDEX on an unknown column, CREATE VIEW or CREATE PROCEDURE naming an unknown column. A failed DML or a CREATE TABLE name clash doesn't.
- **Theory:** in 6.0 the failed DDL's savepoint undo drops the table's pending format change while the RDB$FIELDS update survives. Candidates to bisect: the metacache merge `cbc687dbe7`, or `8b4093cd07` (rebuild indexes on alter field).
- **Next:** bisect, screen against open issues, then an issue with the repro and a qa test (regression rule).
- **Related:** [format-outdated-after-alter-type.md](format-outdated-after-alter-type.md), another ALTER COLUMN TYPE find on 6.0 (dependents not revalidated); different symptom.
