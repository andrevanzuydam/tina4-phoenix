I've tested this on 6.0.0.2535 and it is still an issue. It isn't the domain: any comparison of two exact numbers with different scales overflows when the one with fewer decimals is big enough - `cast(1 as numeric(16,5)) < 99999999999999.99` fails the same way. It looks like `CVT2_compare` rescales both sides to the smaller scale in 64 bits, and `99999999999999.99` at scale 5 doesn't fit, so every insert into the domain fails - even `1.00`.

Build: snapshot `d361290` (6.0.0.2535), SuperServer, macOS arm64.

```sql
create domain invalid_domain as numeric(16,5) default 0
  check (value between -99999999999999.99 and +99999999999999.99);
create table test_table (test_col invalid_domain);
insert into test_table values (1.00);
```

```
Statement failed, SQLSTATE = 22003
arithmetic exception, numeric overflow, or string truncation
-numeric value is out of range
```

Checked with help from Claude (AI); I ran and reviewed the script and results.
