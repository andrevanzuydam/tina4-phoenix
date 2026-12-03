I've tested this on 6.0.0.2535 and most of it is implemented by package constants (#8916, merged May 2026). I checked them against the uses named in this ticket.

Package constants work in DML, in PSQL, and in a domain `CHECK` - the original example, and the check is enforced. They aren't accepted in a `DEFAULT` clause, for a domain or a column, which was the other half of the original example. Can this be closed as done by #8916, or is `DEFAULT` support still planned?

Build: snapshot `d361290`, SuperServer, macOS arm64.

```sql
create package kinds as
begin
  constant k_min smallint = 1;
  constant k_max smallint = 3;
  constant min_year integer = 1950;
end;
```

| Use | Result |
|---|---|
| `select kinds.k_min ...` | works |
| trigger: `if (new.yr < kinds.min_year) then new.yr = kinds.min_year;` | works (1900 -> 1950) |
| `create domain ... check (value in (kinds.k_min, kinds.k_max))` | works, value 2 rejected with a validation error |
| `create domain ... default kinds.k_min` | Token unknown - `kinds` |
| `create table t2 (k smallint default kinds.k_min)` | Token unknown - `kinds` |

Checked with help from Claude (AI); I ran and reviewed the script and results.
