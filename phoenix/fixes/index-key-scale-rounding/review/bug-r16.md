# The bug (no upstream issue yet)

An indexed lookup with a strict < or > bound loses rows when the index key of the search value is a rounded value. btr.cpp compress() converts the search value to the key's type: for NUMERIC(18,x) / DECIMAL(18,x) (INT64 keys) and NUMERIC(38,x) (INT128 keys) it's rounded to the column's scale; for SMALLINT, INTEGER and NUMERIC(<=9,x), and for DOUBLE PRECISION and FLOAT columns, it's converted to a double. The strict bound then excludes the key the value was rounded to, and drops rows that satisfy the condition. Scale-0 BIGINT and NUMERIC(18,0)/(38,0) fail the same way when the search value is a string, DOUBLE PRECISION or DECFLOAT (rounded to a whole number).

```sql
create table c1 (v numeric(18,1)); create index c1_v on c1 (v); commit;
insert into c1 values (0); insert into c1 values (1); commit;
select count(*) from c1 where v < 0.01;   -- master: 0 through the index; natural plan: 1
select count(*) from c1 where v > 0.96;   -- master: 0 through the index; natural plan: 1
```

Also on released 5.0.4.

In scope too, by the author's decision (one PR): under an OR the optimizer copies the index scratch per branch, and IndexScratchSegment's copy constructor (Optimizer.h) left out `scale`, which the fix relies on, so an equality through an OR missed rows: index (b, a), a NUMERIC(18,1), rows (1,0.5),(2,0.5),(1,0.0): `a = '0.5' and (b = 1 or b = 2)` gives 1, natural plan 2 (master and 5.0.4). The fix adds `scale(other.scale)` to the copy constructor. Earlier review rounds asked for it as a separate issue; it is now part of this one. The fix is meant for an upstream pull request against Firebird master (6.0). Separate, already known to the author and out of scope: a value that overflows the key's INT64/INT128 (BIGINT/NUMERIC(x,0) at the value's own scale, e.g. 1.0000000000000000000001 or '1e400', and long text such as '0.9999999999999999999999' on NUMERIC(18,x)), keyed as MIN/MAX, FLOAT values compared with INTEGER columns, FLOAT (32-bit) columns, DECFLOAT(16) columns with finer values, text-to-double conversion of long digit strings, BIGINT/NUMERIC(18,x) compared with DOUBLE values (the boolean compares in double), DECODE returning a value of another type than it describes, INT128/text values whose conversion to double isn't correctly rounded (e.g. 32766.9999999999999999999 on INTEGER), DOUBLE columns against DECFLOAT(16) values (compared in 16 digits), long text on DOUBLE columns (converted to the wrong double), DATE against TIMESTAMP WITH TIME ZONE, TIME against TIMESTAMP, double keys raising on DECFLOAT Infinity/NaN or '1e400' where the natural plan answers, underflowing text ('1e-7000') keyed as MAX, DECFLOAT Infinity or overflowing DECFLOAT with traps off (a garbage key), INT128 columns in ODS 13.0 databases (keyed as DECFLOAT), and text the key conversion and the comparison parse differently ('- 1', 20-digit text on BIGINT).

