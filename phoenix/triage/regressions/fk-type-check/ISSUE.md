# Issue - posted 2026-12-07 as [FirebirdSQL/firebird#9414](https://github.com/FirebirdSQL/firebird/issues/9414)

**Title:** Foreign key type check is skipped when the master table was created in the same transaction (regression in 6.0)

---

Since e19bbc7846, a foreign key whose column type doesn't match the referenced key is accepted when the master table was created earlier in the same transaction. 3.0, 4.0 and 5.0 refuse it with "partner index segment no 1 has incompatible data type", and so does 6.0 before that commit.

```sql
set autoddl off;
create table m1 (id varchar(10) primary key);
create table d1 (id integer references m1(id));
commit;
```

| Build | Result |
|---|---|
| 3.0.14, 4.0.7, 5.0.4 | refused: partner index segment no 1 has incompatible data type |
| 6.0 at `b2833be6f4` (parent of `e19bbc7846`) | refused |
| 6.0 at `e19bbc7846` | accepted - D1 gets an INTEGER foreign key on a VARCHAR key |
| master `427c899009` (6.0.0.2550) | accepted |

With the master table committed first, the check still runs and the foreign key is refused.

The check in `StoreIndexNode` (DdlNodes.epp, around line 13623) now runs only `if (const auto relVer = partnerRelation->getVersioned(tdbb, idx.idx_primary_relation, CacheFlag::AUTOCREATE))`. For a table created earlier in the same uncommitted transaction that returns nothing, so the check is skipped without an error. Before e19bbc7846 it ran on `partnerRelation` every time. I haven't attempted a fix, since it depends on how the new metadata cache should return the transaction's own version - happy to send a patch if you'd like one.

It also hides #8714 on master: that script passes on 6.0 only because the failing foreign key is no longer refused.

A firebird-qa test is ready on my fork - [fix/fk-type-check-test](https://github.com/andrevanzuydam/firebird-qa/tree/fix/fk-type-check-test): green on 3.0, 4.0, 5.0 and `b2833be6f4`, red on master. I'll name it after this issue.

Prepared with help from Claude (AI); I reviewed it and ran the tests.
