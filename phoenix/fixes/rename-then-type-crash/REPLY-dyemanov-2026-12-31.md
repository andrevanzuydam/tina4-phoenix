# Replies to dyemanov's review of #9479 - posted 2026-12-31: r5111709731, r5111709860, r5111710028

Review: https://github.com/FirebirdSQL/firebird/pull/9479#pullrequestreview-6556629854 (CHANGES_REQUESTED, 2026-12-30).
On approval: push `49cc43faba` (fork branch `fix/gh-9471-review`) onto `fix/gh-9471` as a new commit, no force-push, then post each reply in its own review thread.

---

## 1. In the thread on DdlNodes.epp:11440 (https://github.com/FirebirdSQL/firebird/pull/9479#discussion_r5095284096)

Done in `49cc43faba`. The column's collation now goes whenever the new type isn't text, as well as when it has another character set. Today the change is refused before it gets there ("Cannot change datatype for column "N" from a character type to a non-character type"), so nothing behaves differently yet.

## 2. In the thread on DdlNodes.epp:11341 (https://github.com/FirebirdSQL/firebird/pull/9479#discussion_r5095316955)

`textType` yes, flags no.

- `textType`: set now from the kept character set and collation, as every other way out of `DDL_resolve_intl_type` does. Nothing on this path reads it today (`updateRdbFields` and `storeGlobalField` take `charSetId` and `collationId`), but a 0 left there would catch the next caller.
- `FLD_national`: it's a parse-time marker, read only inside `DDL_resolve_intl_type`. A stored column has no such flag; its character set is in `charSetId`. The old code copied the flag from the relation's field, which METD never sets, so it cleared an NCHAR the user wrote. Measured with `alter table t alter <col> type nchar varying(12)` in a UTF8 database: on master a WIN1250 column stays WIN1250, a column without a character set stays UTF8 (48 bytes), and an INTEGER column becomes NONE. With this change all three are ISO8859_1, 12 bytes.

## 3. In the thread on PackageNodes.epp:792 (https://github.com/FirebirdSQL/firebird/pull/9479#discussion_r5095337296)

It doesn't change what's stored. `CreatePackageConstantNode::dsqlPass` already resolves the type at prepare (PackageNodes.epp:608), without the modifying flag, and that's where the default character set gets attached. When `executeAlter` resolves it again, `charSetId` is already set, so `DDL_resolve_intl_type` returns at "already been resolved once" before either version of the default-charset block is reached; with a COLLATE it goes on, but `charSetId` still keeps the default out. The `true` there only fed the column search the PR removes.

Measured, the same on master and with this change: a UTF8 database with a VARCHAR constant altered to a longer one with no character set, one with COLLATE UNICODE_CI, a WIN1252 one altered back without a character set (it takes the default, on both), and the same script in a NONE database.

Prepared with help from Claude (AI); I reviewed it.

---

## Evidence (not for posting)

- Cases: `review-dyemanov/` - `c1-nontext-target.sql`, `c3-constant-charset.sql` (+ `.out` per engine), the 11 earlier review scripts in `cases/` run by `run-cases.sh` (`cases-master.out`, `cases-r9479-v2.out`).
- New build `r9479-v2` = `cc8ce39df2` + `49cc43faba`, macOS arm64. Every earlier case gives its expected result; `10_local_temporary` gives UTF8 on master too (finding 7 of review-1, older than this PR, not touched).
- gh_9471 and gh_9472 pass. qa subset (table, domain, package, intl, view, ltt + 24 bugs tests that ALTER a type, 132 tests): 5 fail on master `1e3faa8d16` and 6 with the change. The extra one, `intl/test_non_ascii_firebird_and_trace_utf8`, failed 3 of 3 on the new engine with "fopen failed" reading `firebird.log` through the service: the new engine copy had none. It passes once the file exists (`qa.sh setup` now creates it). The branch's base is `ab8ca77377`, older than that master.
- Fork CI: run 52981346246 on `fix/gh-9471-review`.
