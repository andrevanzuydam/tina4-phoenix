# Recheck of the close list, 2026-12-27

Every issue on [CLOSE-LIST.md](../CLOSE-LIST.md) and every close-out we posted earlier, run again on master 6.0.0.2626 (`1e3faa8d16`, the `m` slot), embedded, a fresh database each. `rerun.sh <engine root> <n> ...` runs `src/<n>.sql` (or the extra steps for 2149, 2472, 4719) and writes `out/<n>.out`; `out/<n>.verdict` holds the one-line verdict.

The earlier scripts for batches 9 to 17 were never saved; their tests are rebuilt here from the issue text (`src/<n>.sql` or `src/<n>.sh`, each with the recorded and the expected result at the top).

## Saved scripts, rerun (28)

| Issue | Recorded | 2026-12-27 on `1e3faa8d16` | Verdict |
|---|---|---|---|
| 1057 | UDFs obsolete | `I64NVL` can't be declared ("module name or entrypoint could not be found"); COALESCE works | SAME |
| 1213 | `bin_and(2, 2 + 4)` works | 1 row | SAME |
| 1625 | the query returns both rows | a, b | SAME |
| 1833 | gone on master | the trigger's CREATE fails, the next update works (F01 = 2) | SAME |
| 1916 | 63,454 code points through an index | 63,454 loaded, found by the index, ordered by it | SAME |
| 2084 | line 4, column 8 | line 4, column 8 | SAME |
| 2149 | restore warns and completes, PSQL kept | restore rc 0 with warnings; procedure and trigger kept (calling P then says the inactive index isn't there) | SAME |
| 2227 | same error twice, DROP works | same | SAME |
| 2243 | `-0e0` and `0e0` match through an index | all 1; the unique index refuses the pair | SAME |
| 2276 | BLOB_0 and BLOB_1 | BLOB_0, BLOB_1 | SAME |
| 2288 | "Zero length identifiers are not allowed" | same, four statements | SAME |
| 2472 | `COMPUTED BY (NULL)` first, the real one later, replay works | same; the replayed database has the computed source | SAME |
| 2709 | commits, no bugcheck | constraints listed, server alive | SAME |
| 2984 | "Cannot CREATE/ALTER/DROP TABLE in SYSTEM schema" | same | SAME |
| 3240 | computes | 3 | SAME |
| 3307 | validation error | validation error for 31, 32, 60 characters | SAME |
| 3440 | both ALTERs commit | both views altered | SAME |
| 3647 | the table drops | dropped | SAME |
| 3908 | NULL, no abort | NULL | SAME |
| 4010 | the duplicate refused; index and scan agree | same | SAME |
| 4177 | recreates, FK shown | FK and PK listed | SAME |
| 4249 | the next CREATE TABLE works | T2 created after the refused 17-segment key | SAME |
| 4263 | case-sensitive | 0 for 'c', 1 for 'C' | SAME |
| 4538 | ISO8859_1 to ISO8859_2 | ISO8859_2 | SAME |
| 4719 | neither word in `src` | 0 matches in `1e3faa8d16` | SAME |
| 4858 | compiles without the alias | runs, DB_KEY 8 bytes | SAME |
| 5011 | returns 1 | 1 | SAME |
| 9484 | green on master | INDEX_ROWS 1 | SAME |

Not rerun: 1361 - its script uses the Python driver, which hides parameter bugs; its 2026-12-07 recheck used isql and fbparam ([issues/1361](../issues/1361/)).
