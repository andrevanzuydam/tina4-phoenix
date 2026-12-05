I've tested this on 6.0.0.2535 and it is still an issue. `ORDER BY` on a blob column and `GROUP BY` on one both prepare and run; `GROUP BY` groups by the blob's contents. The plan in the description was to reject both at prepare time.

Build: snapshot `d361290` (6.0.0.2535), SuperServer, macOS arm64.

```sql
create table t (b blob sub_type text, i int);
insert into t values ('b', 1);
insert into t values ('a', 2);
select i from t order by b;            -- 1, 2
select b, count(*) from t group by b;  -- 'b' 1, 'a' 1
```

Checked with help from Claude (AI); I ran and reviewed the script and results.
