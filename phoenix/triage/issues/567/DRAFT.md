I've tested this on 6.0.0.2535 and it is still an issue. It looks like the CHECK constraint's bounds are converted to the domain's `NUMERIC(16,5)`, and `99999999999999.99` with five decimal places doesn't fit, so every insert fails - even `1.00`. `CREATE DOMAIN` accepts the domain without a warning.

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
