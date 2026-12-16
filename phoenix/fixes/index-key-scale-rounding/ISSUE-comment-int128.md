# Comment on #9438 - posted https://github.com/FirebirdSQL/firebird/issues/9438#issuecomment-7759509829 (2026-12-16)

Two more ways this lookup misses rows turned up while I tested #567 on top of the PR. Both are on master too, and both miss even on an equality:

```sql
create table zb (v bigint); create index zb_v on zb (v);
create table z42 (v numeric(4,2)); create index z42_v on z42 (v); commit;
insert into zb values (1); insert into z42 values (-0.07); commit;
select count(*) from zb where v = cast(1 as numeric(38,38));       -- 0 through the index, should be 1
select count(*) from z42 where v = cast(-0.07 as numeric(38,38));  -- 0 through the index, should be 1
```

Both need an INT128 value with more decimal places than the column. On BIGINT, a column scale of 0 reads as "no scale" when the key is built. So the key is made at the value's scale of -38, and it doesn't fit. On NUMERIC(4,2), keyed as a double, the INT128 value converts to a double next to the column's -0.07. #9439 now covers both in a second commit, `56e0273224`, and FirebirdSQL/firebird-qa#65 has four more checks for them.

Found with help from Claude (AI); I reviewed it and ran the scripts.
