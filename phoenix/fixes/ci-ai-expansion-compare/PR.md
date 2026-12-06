# Pull request draft - not posted

**Title:** Fix #4388 - Bug with case insensitive and accent insensitive collation: group by, distinct and "=" work different, recreate PK "explode"
**From:** `andrevanzuydam/tina4-phoenix:fix/ci-ai-expansion-compare` (`52a09dfb51`) **into** `FirebirdSQL/firebird:master`

---

Fixes #4388.

Under a PXW_INTL collation that's case and accent insensitive, the key of Ü equals the key of UE (the expansion), as `LC_NARROW_string_to_key` drops the secondary and tertiary levels. `LC_NARROW_compare` still separates them by its expansion tie-breaker ("quandary"). So unique keys, DISTINCT and index lookups see MÜNCHEN = MUENCHEN while `=` and GROUP BY don't: three rows enter a primary key that then can't be rebuilt, GROUP BY gives 3 groups and DISTINCT 2.

The change: the comparison skips that tie-breaker when the collation is accent insensitive, where the key has no level to tell them apart. Accent sensitive collations keep it (their secondary level already separates Ü from UE in both). The key code is unchanged, so existing indexes are untouched; under CI_AI a duplicate is now refused on insert rather than at the next rebuild.

## Testing

19 checks through isql in WIN1252 ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/ci-ai-expansion-compare)): Ü/UE, Ä/AE, Ö/OE equal; U/UE different; DISTINCT and GROUP BY agree; unique index and PK refuse the pair; indexed `=` finds both rows; CI and plain PXW_INTL unchanged. On master 9 fail; with the change all 19 pass.

firebird-qa: the 364 tests with collations or WIN125x fail the same tests on master and with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
