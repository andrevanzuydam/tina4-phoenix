# Review r1 - list-distinct-char-padding (#8811)

Branch `origin/fix/list-distinct-char-padding` (`19ccc64f96`), one commit on top of upstream/master; merges cleanly into today's upstream/master (`54936f761c`). No upstream commit since the merge base touches `AggNodes.cpp` or `intl.cpp`.

## The change

`src/dsql/AggNodes.cpp`, `AggNode::execute`: every value read back from the DISTINCT / WITHIN GROUP sort is now passed to `aggPass` through a copy of the descriptor run through `INTL_adjust_text_descriptor` when it is `dtype_text`.

## Is it right

- Cause is correctly identified. `aggPass(tdbb, request)` stores the value with `MOV_move` into `asb->desc`, a CHAR(7) UTF8 of 28 bytes, so the value is padded to 28 bytes. On read-back `asb->desc` keeps `dsc_length` 28, and nothing cuts it to 7 characters, unlike `FieldNode::execute` (`ExprNodes.cpp`, `if (impure->vlu_desc.dsc_dtype == dtype_text) INTL_adjust_text_descriptor(...)`). That's why the issue shows the bug for multi-byte charsets only.
- Both read-back paths are covered: `distinct` (with and without `asb->intl`, the value sits at `keyItems[1]` offset in both) and `sort` (`LISTAGG ... WITHIN GROUP (ORDER BY ...)` without DISTINCT, which the issue also shows at 86 chars: `LISTAGG_UTF8_ASCII_ONLY`).
- The copy (`itemDesc`) is needed: `desc` is reused across loop iterations, so shrinking it in place would truncate later values. Good.
- The fix sits in the shared `AggNode::execute`, so it covers LIST, LISTAGG, MAX/MIN, ANY_VALUE and custom aggregates with DISTINCT in one place. That's the right spot; a ListAggNode-only fix would leave `octet_length(max(distinct u))` different from `octet_length(max(u))`.
- Data in the sort was written by `MOV_move` into the same text type, so it is well-formed and `charSet->substring` can't throw on it. Single-byte charsets only pay `INTL_charset_lookup` per row (same cost as the record path). No lifetimes, no shared state: everything is in request impure.
- Siblings checked: `RankAggNode::execute` reads its sort the same way but the value is the integer rank argument; `PercentileAggNode` sorts numeric/date values. Neither needs the change. Window aggregates with only PARTITION BY go through the same `AggNode::execute`, so they're covered.

## Findings

1. **should-fix** - `phoenix/fixes/list-distinct-char-padding/test.py` CASES: the WITHIN GROUP sort path without DISTINCT (the `else` branch at `AggNodes.cpp:571`) is changed but not tested, and the issue reports it as broken (`listagg(u, ':') within group (order by u)` = 86). Add
   `("listagg-sorted-utf8-char", "char_length(listagg(u, ',') within group (order by u))", "23")`
   which should be red on master and green with the fix. Without it the PR text ("LIST(DISTINCT) and LISTAGG(DISTINCT)") under-describes what the change fixes.
2. **should-fix** - test.py SETUP: all values are ASCII. The issue's sharper case is non-ASCII multi-byte (`'ω'`, `'€'`, `'𝄢'` = 2/3/4 bytes, list(distinct v) = 80 chars). Add one row with a 4-byte character in the UTF8 CHAR column and a case like `char_length(list(distinct u))` over it, so the `substring` character count is exercised on a value that isn't 1 byte per character.
3. **nit** - `AggNodes.cpp:573-574` comment: the team writes issue refs as "(see #8811)", not "- #8811". Suggest:
   `// A value read back from the sort has the byte length of its descriptor: cut a multi-byte CHAR to its declared characters, as FieldNode::execute does (see #8811).`
   Also keep lines under ~100 chars (the second comment line is fine; the first is near the limit).
4. **nit** - behaviour change worth one line in the PR: `MAX/MIN(DISTINCT <utf8 char>)` now returns a descriptor of the character length (7 bytes for 'ab' in CHAR(7)) instead of 28, so `octet_length(max(distinct u))` changes from 28 to 7 and `max(distinct u) || 'x'` loses 21 trailing spaces. That matches the non-DISTINCT result, which is the point, but a reviewer will want to see it said. No firebird-qa test pins the old value (grep of `tests/` for LIST/LISTAGG DISTINCT and WITHIN GROUP over CHAR UTF8: `functional/intfunc/listagg/test_03.py` uses VARCHAR(1), `bugs/core_6086_test.py` VARCHAR; nothing else relevant).
5. **nit** - the issue's WIN1250 ASCII-only output (`q*:w*:e*`, 2 chars per item from a CHAR(7)) is odd and is not explained by this change; the branch's test shows 15 for `list(distinct a)` on master already, so it doesn't reproduce here. The PR shouldn't claim that part; if asked, say it isn't reproduced on master.
6. **nit** - firebird-qa: upstream will want an end-to-end test (`tests/bugs/gh_8811_test.py`). The reporter (Pavel Zotov) usually writes it; the PR can offer the script's cases.

## Upstream duplicates

`gh pr list --state all` for "8811", "AggNode::execute", "INTL_adjust_text_descriptor", "LIST DISTINCT padding": nothing. Issue is open, no comments. `git log upstream/master --grep=8811`: nothing.

VERDICT: merge after fixes
