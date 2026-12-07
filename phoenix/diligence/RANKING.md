# Fixes ranked for the upstream gate - 2026-12-07

Every prospective PR goes through the gate ([review.md](../../../claude-skills/firebird-phoenix/references/review.md) in the skill): independent review until a round finds nothing to change, red/green on the current base, full-suite pairs, metrics. Prepared packs leave out the intro note. How #9407 and #9413 are received sets how many go up.

Ranked by the gate's step 1: silent wrong results or damaged data first, then crashes, then wrong errors and hangs, then tools and docs. Within a rank: released versions affected, smaller diff, no design question. This is a ranking from the titles and our notes, not yet a verdict - the review may move a fix down or out.

Out of the queue: #9280 (posted, #9413), the profiler hang (posted, #9407), #9222 (mariuz's #9223 is better). #8359 waits on a comparison with aafemt's #8825.

## Batch 1 - wrong results and damaged data, plus the two crashes that hit live data

| # | Fix | Issue | Why it's here |
|---|---|---|---|
| 1 | `overlay-binary-blob` | #5629 | OVERLAY on a binary blob corrupts the first row - damaged data |
| 2 | `drop-column-check-cleanup` | - | dropping a column erases every CHECK constraint of its table - integrity rules lost silently |
| 3 | `dbkey-concatenation` | #4852 | DB_KEY lookup through a concatenation finds the wrong rows |
| 4 | `derived-volatile-column` | #2667, #6061, #8743 | a derived column made of GEN_ID changes at each reference - wrong results |
| 5 | `view-outer-join-expr` | #5250 | a view's COALESCE survives an outer join that finds no row - wrong results |
| 6 | `acl-name-case` | #8212 | grants to P1 and "p1" overwrite each other - wrong permissions |
| 7 | `udr-system-attachment` | #6843 | a UDR in an expression index crashes the garbage collector |
| 8 | `grant-package-acl` | #5558 | a GRANT on a table to a package stops the engine |

## Batch 2 - more wrong results

`distribute-equalities-collation` (#6343), `ci-ai-expansion-compare` (#4388), `sort-ci-multi-key` (#6196), `blob-compare-priority` (#3646), `numeric-compare-scale` (#567), `nan-compare` (#2591), `double-to-bigint-range` (#8959), `crc32-byte-order` (#7898), `remote-blob-seek-segment` (#9101), `list-distinct-char-padding` (#8811), `merge-row-count` (#4722), `positioned-row-count` (#6065), `cursor-subquery-field` (#5646), `bin-shift-width` (#5509), `fk-null-parent-key` (#5248), `charset-none-capacity` (#5036).

## Batch 3 - security and the remaining crashes

`rename-column-privileges` (#5775), `drop-relation-default-class` (#6868, #8002), `column-security-class-cache` (#5392), `view-trigger-column-grant` (#6491), `deep-expression-crash` (#739), `view-check-option-procedure` (#3191), `index-expression-self-read` (#4107), `create-table-retry` (#4067), `gbak-se-swallowed` (#9228).

## Later - wrong errors, isql/gbak tools, docs

The rest of the 85, isql `-x` extraction fixes first (a broken metadata script breaks a restore), docs and build-file fixes last.

## Later: test audit (Andre, 2026-12-07)

Audit our own tests against the testing method (firebird-phoenix `references/testing-method.md`): every `phoenix/fixes/*/test.py`, every `phoenix/triage/issues/*` script behind a posted comment, and our firebird-qa branches - driver used for parameters, the reporter's path, charset and dialect, preconditions guarded, red/green kept, clean-up. Same shape as the close-out audit: an agent per batch, verdicts in a ledger.
