# Answers to review round 1

Every finding answered test-first: the case went into `test.py` (or `gen.py`), red on the build it was found on, then the code changed. The fix moved from `compress()` to the optimizer in `b85c78d745`.

| Finding | Test | Red on | Answer |
|---|---|---|---|
| r1b-1 blocker: padded text and CHAR values raise a DECFLOAT conversion error | `char-eq`, `blank-string-lt`, `bigint-pk-blank`, `char-join-pk`, `varchar-join-pk`; sweep values `' 0.01 '`, `'1 '`, `cast('1' as char(10))`, `cast('0.1' as char(5))` | `e3de0beb31` (SQLSTATE 22018), master answers | Gone: no conversion at run time any more. Green on `b85c78d745`. |
| r1a-1 blocker: DECFLOAT traps fire on 38-digit keys | `traps-inexact-lt`, `traps-inexact-eq` | `e3de0beb31` (SQLSTATE 22000), master answers | Gone, same reason. Green. |
| r1a-2 / r1b-2 cost per lookup | - | - | No run-time code left: the bound's inclusion is decided once at prepare, in `Retrieval::matchBoolean`, next to the "DATE <op> TIMESTAMP" case that does the same thing. |
| r1b-3 shape | - | - | Taken as r1a suggested (prepare time) rather than `MOV_compare` per key. The price: an exact literal at a finer scale (`v < 1.000`) scans its bound inclusively and the boolean drops the extra rows; `exact-finer-zeros` still 1. |
| r1a-3 / r1b-4 idx_numeric sibling (INTEGER, SMALLINT, NUMERIC(9,x) keyed as doubles) | `integer-finer`, `integer-max-finer`, `n92-finer-lt`, `n92-finer-gt`; sweep values `1.0000000000000000000001`, `0.9999999999999999999999`, `cast(1.00000000000000001 as numeric(18,17))` | master and `e3de0beb31` | Fixed by the same condition (`matchDesc.isExact()` covers short and long). Green. |
| r1a-4 forceInclude per key, not per segment | - | - | Gone with the `compress()` change: exclusion is per segment at prepare. |
| r1a-5, r1a-6, r1b-5 helper and style nits | - | - | Gone with the helper. |
| r1a-7 paths master got wrong (DML, expression/partial index, middle segment, joins, ORDER+INDEX) | `delete`, `expression-index`, `partial-index`, `compound-middle`, `join-double`, `order-and-index`, `two-sided`, `in-list-rounded` | master (all but `in-list-rounded`) | Green on `b85c78d745`; listed in the PR text. |
| r1a-8 / r1b-6 test gaps | as above; qa test gets a padded-text and a CHAR-join case | | `>=6.0` stays: the expected plan text names the PUBLIC schema. |

The sweep with the new values (10,899 statements) found 8 more statements wrong on master and on the fix alike: BIGINT / NUMERIC(18,0) with `1.0000000000000000000001`. That's the int64-key-edge bug (MIN/MAX clamp at the value's own scale), not rounding, written up in [int64-key-edge.md](../int64-key-edge.md).
