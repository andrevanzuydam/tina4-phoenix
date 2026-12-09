# Answers to review round 8

Fix `8b904bc52f`. New cases in `test.py` first.

| Finding | Test | Red on `b19f853143` | Answer |
|---|---|---|---|
| r8b-1 text on DOUBLE compared as DECFLOAT | tried `double-text-cast`, `double-text-psql`, then taken out | red on `b19f853143` and master, and still red with the bound included | Not this bug: the text converts to a double above 0.1 (`cast(cast('0.0999...9' as varchar(50)) as double precision) - 0.1` = 2.8e-17, measured), so even `v >= ...` misses the row - the not-correctly-rounded text-to-double sibling (r3a), separate. Shorter text compares as a double on both sides (`v < cast('1.0000000000000000000001' as varchar(30))`: index = natural on master and the fix), so the DOUBLE/FLOAT branch stays DECFLOAT-only. |
| r8a test gap: outer rows rounding different ways | `join-mixed-rounding` (0.01, 0.06, 1.00, NULL into NUMERIC(18,1)) | - (3 on the fix; master 2) | Pins that the bounds are decided per lookup. |
| r8b-2 double keys by type | `reads-integer-*` pin it | - | Kept and said in PR.md as deliberate: a SMALLINT/INTEGER segment's scale would have to travel through `irb_scale`, where 0 already means "the value's own scale" for scaled keys - the int64-key-edge path. The rule now only fires for values over 5 places finer (round 7). |
| r8b-4 skip the compare when nothing can round | - | - | Skipped when the value already has the key's type and scale. |
| r8a / r8b comments | - | - | Halved; the makeKeys comment is two lines; `case` labels level with the switch, as the neighbouring one. |
| r8a `keyRounded` name, error list, two blocks; r8b-5 `init()`, enum | - | - | Kept: the header says it's "rounded into the range"; the error list and `init()` follow the two catches next to it. |
| r8b-3 placeholders | - | - | Renamed when the issue is posted. |
| r8a siblings (DATE vs TIMESTAMP WITH TIME ZONE, TIME vs TIMESTAMP, underflow keyed as MAX) | - | measured by r8a on both builds | Separate; GATE other findings. |
| r8b-7 DML, navigational | `delete`, `navigational` (already there) | | PR.md names the DML consequence. |
