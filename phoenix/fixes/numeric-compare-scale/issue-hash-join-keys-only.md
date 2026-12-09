# Issue draft - not posted

**Title:** Hash join keys of exact numerics with different scales overflow

---

An equality join between two exact numerics of different scales fails with "numeric value is out of range" when the optimizer picks a hash join, even though the values are equal or plainly different. The hash join will cast both keys to one common type first - the wider type at the smaller scale - so a big value with few decimal places can't fit. The same rows answer through a nested loop.

This is the hash-join side of #567. The comparison itself is fixed in PR_LINK, which leaves hash-join keys alone.

Tested on 6.0.0.2561 (`cfe5b4e429`) and with PR_LINK applied; both give the same errors below. The nested loop line fails on master and returns 1 with the PR.

```sql
create table a (n numeric(18,5));
create table b (m numeric(18,2));
create table h (h numeric(38,0));
create table hs (h numeric(18,2));
create table vc (v varchar(30));
commit;
insert into a values (1);
insert into b values (99999999999999.99);
insert into b values (1);
insert into h values (10000000000000000000000000000000000000);
insert into hs values (1.5);
insert into vc values ('99999999999999.99');
insert into vc values ('1');
commit;
set list on;
-- INT64 keys: the NUMERIC(18,2) key is cast to scale -5 and overflows
select count(*) as int64_key from a join b on a.n = b.m;
select count(*) as in_subquery from a where a.n in (select m from b);
-- the same rows through a nested loop
select count(*) as nested_loop from a join b on a.n <= b.m and a.n >= b.m;
-- INT128 keys: the NUMERIC(38,0) key is cast to scale -2
select count(*) as int128_key from h join hs on h.h = hs.h;
-- a string key is cast to the number's type
select count(*) as string_key from a join vc on a.n = vc.v;
```

Every `select` except `nested_loop` fails on both builds with:

```
Statement failed, SQLSTATE = 22003
arithmetic exception, numeric overflow, or string truncation
-numeric value is out of range
```

Expected: `int64_key` 1, `in_subquery` 1, `int128_key` 0, `string_key` 1.

Two ways to fix it that I looked at:

- Give the key the next wider type when the rescaled value might not fit (SMALLINT to INTEGER, INTEGER to BIGINT, BIGINT to INT128). I tried this, and the cast around each key hides the shared column from the optimizer's equivalence classes, so three-way joins change plan: `PLAN HASH (A, B, C)` became `PLAN HASH (A, HASH (B, C))` for 88 of 330 chains in a sweep, some that can never overflow. It also can't help INT128 keys, which have nothing wider.
- Treat a key whose cast overflows as "no match": a value that doesn't fit the other key's type can't equal anything on that side. Key sizes and plans would stay as they are, and it covers INT128 and string keys too. It touches HashJoin and the merge fallback, so I'd like to hear whether that's the direction you want before writing it.

Prepared with help from Claude (AI); I reviewed it and ran the scripts.
