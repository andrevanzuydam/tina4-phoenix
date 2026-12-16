# Pull request - posted as https://github.com/FirebirdSQL/firebird/pull/9463 (2026-12-16)

**Title:** Fix #5629 - OVERLAY with binary blob - data corruption
**From:** `andrevanzuydam/tina4-phoenix:fix/gh-5629` (`c9fc0df366`, one commit on `b84db08316`) **into** `FirebirdSQL/firebird:master`

---

Fixes #5629.

OVERLAY on a binary blob gives a corrupt result on the first row of a query: every byte except the placed ones comes back as '.'. Later rows are right, so a single-row query is always wrong. With this change every row reads its blob arguments the same way, the first one included.

```sql
create table t (b blob sub_type binary); commit;
insert into t values (x'000102030405'); commit;
select overlay(b placing x'FF' from 3 for 1) from t;   -- master 2E2EFF2E2E2E, fixed 0001FF030405
```

## Fix

`evlOverlay` builds the BPB for reading its blob arguments from `impure->vlu_desc`, and that isn't set until the result is made further down. On the first call it's still zeroed. As a non-blob it answers `isc_blob_text` for the subtype and NONE for the character set, so a binary blob is opened through the binary-to-text filter. From the second call on, the descriptor holds the previous result's blob type and the read is right.

The result's blob descriptor (`getResultBlobSubType()` and the result text type) is now made before the blobs are read, and both BPBs come from it. The result is then made from the same subtype.

## Changes you'll see

The first row will also transliterate a text blob in another character set into the result's, as later rows already did. Placing an ISO8859_1 blob into a UTF8 one used to pass its raw bytes into the UTF8 result on the first row, which made 10 bytes of broken UTF8 instead of 12. Blobs of other subtypes change the same way on the first row:

- a user subtype (`blob sub_type -1`) no longer fails with "filter not found to convert type -1 to type 1";
- a BLR blob (`rdb$view_blr`) with text placed in it is no longer turned into its printed form;
- a BLR blob with a text blob placed in it now raises "filter not found", as later rows already did. Master returned the printed form with no error.

## Testing

- [`test.py`](https://github.com/andrevanzuydam/tina4-phoenix/blob/phoenix/phoenix/fixes/overlay-binary-blob/test.py) (isql, embedded): 15 checks, each result compared in full with the same value built from SUBSTRING and ||. It covers the issue's 403-byte first row, every row, a single-row query, a longer insert, a binary placing blob, the charset case, the three subtype cases above, and text blobs and VARCHAR as controls. On master `b84db08316` 10 fail; with the change all 15 pass.
- firebird-qa: new test `gh_5629_test.py` on [andrevanzuydam/firebird-qa:fix/gh-5629-test](https://github.com/andrevanzuydam/firebird-qa/blob/fix/gh-5629-test/tests/bugs/gh_5629_test.py). It fails on master and passes with the fix. The ten firebird-qa tests that use OVERLAY fail nothing new, and the full suite fails nothing that passes on master: 122 failures against master's 123, the one fewer being this test itself.
- Debug build: a Linux debug build of the fix (aarch64, `--enable-developer`) runs the test cases and the qa script with no assertion in firebird.log. Its only failed statement is the BLR blob with a text blob placed in it, which is meant to raise "filter not found". The debug build of master fails the two first-row cases and raises no assertion either.
- Fork CI: [run 49469445826](https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/49469445826) on `c9fc0df366`, 22 of 23 builds green. macOS arm64 never got a runner on the fork (cancelled after 15 minutes with no step, nine tries); the tests above ran on macOS arm64 builds.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
