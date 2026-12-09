# Answers to review round 4

Fix `1039c7281e`. Cases went into `test.py` first, red on `1807bb8b83`, then green.

| Finding | Test | Red on `1807bb8b83` | Answer |
|---|---|---|---|
| r4b-1 blocker: direction-blind | `reads-away-lt`, `reads-away-gt`, `reads-away-desc`, `reads-away-int128` (100 rows each of 0.1 and 0.9), `reads-toward-lt` (the side that must still include), `limit-rounded-away` | 101 reads; "numeric value is out of range" | `BTR_make_bounds` passes compress() the side of each excluded bound (ascending upper / descending lower = "v < x", include when the value is above its key; the others below). 1 read, master's 2. |
| r4b-1, second half: a comparison that fails | `limit-rounded-away` | as above | Even with the direction, `MOV_compare` overflowed there (the key rescaled to the value's scale 7) and the catch included the key. A failing comparison now keeps the bound as it was - master's behaviour, never an error master didn't raise. |
| r4a-1 / r4b-2 earlier equality segment | `reads-compound-equality` | 100 reads, master 0 | The side is passed for the key's last segment only. |
| r4a-3 / r4b-5 broad catch, `init()` | - | - | The neighbours' shape: stuff, rethrow anything but `isc_arith_except`, `isc_decfloat_invalid_operation`, `isc_decfloat_inexact_result`, then `init()`. `traps-inexact-*` stay green. |
| r4a-2 / r4b-4 double-key cost | `reads-integer-text`, `reads-integer-numeric`, `reads-integer-decfloat` pin 101 | - | Kept and named in PR.md: those values are rounded into a double before a key exists, and r4a showed a round trip can't tell. |
| r4b-3 DECODE returns an uncast value | - | measured on master `52d10d4ff8`: `ix where v < decode(1, 1, 1.0000000000000000000001, cast(0 as double precision))` index 1, natural 2 | Not taken: `DecodeNode` handing back a value of another type than it describes is its own bug, and every prepare-time decision in matchBoolean (the DATE/TIMESTAMP one included) trusts `getDesc`. Moving the double-key rule into compress() would need the column's scale passed for SMALLINT/INTEGER, where 0 already means "the value's own" for scaled keys (the int64-key-edge path). In the GATE file's other findings. |
| r4a-4 qa controls never include | qa `lt_rounded_away`, `gt_rounded_away` | - | With the direction no single-segment key is included and then filtered; the controls are now values rounded away from the range, and the DESCRIPTION says so. |
| r4a-5, r4b-6 nits | - | - | Comment full stops and wording, `default: break;`, explicit `static_cast<SCHAR>` for the scale. `keyRounded` kept: it still answers yes/no. |
| r4a-6 / r4b-7 siblings | - | BIGINT against DOUBLE equality measured on master: `bg where v = cast(9007199254740992 as double precision)` index 1, natural 2 | Separate (the boolean compares in double, the key is exact); GATE other findings. |
