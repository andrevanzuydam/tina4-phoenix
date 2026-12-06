# Pull request draft - not posted

**Title:** Fix #9222 - Regression in FB 6.0: Output message items using plain blr_text/blr_varying fail with string right truncation or malformed string on NONE/OCTETS columns over multi-byte connection charsets
**From:** `andrevanzuydam/tina4-phoenix:fix/dsql-dynamic-text-as-none` (`00bd630c5a`) **into** `FirebirdSQL/firebird:master`

---

Fixes #9222.

Up to 5.0, `DsqlRequest::parseMetadata` reset a text message item's `ttype_dynamic` to `ttype_none`, so clients that send plain `blr_text` / `blr_varying` got NONE and OCTETS bytes as they are. That reset left with `parseMetadata` in #8145. The change puts it back, with its original comment, in `DsqlDmlRequest::metadataToFormat`, which now builds both the input and the output formats.

## Testing

10 checks ([test program on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/dsql-dynamic-text-as-none)), embedded and over the network, UTF8 attachment, items with charset 127. A NONE varchar with 15 bytes, an OCTETS char, `cast('PRIMARY KEY' as char(11) character set none)`, and a Latin-1 byte sent into a NONE column all come back as they are; a UTF8 column is unchanged. On master the first four fail with the report's errors ("expected length 10, actual 15", "Malformed string", "expected length 2, actual 11"); with the change all 10 pass.

firebird-qa: QA_SUBSET. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
