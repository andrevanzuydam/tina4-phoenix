# Pull request draft - not posted

**Title:** Fix #4332 - Usage text of gbak is incomplete
**From:** `andrevanzuydam/tina4-phoenix:fix/gbak-usage-params` (`1147cf7f55`) **into** `FirebirdSQL/firebird:master`

---

Fixes #4332.

gbak's usage text names the value a switch takes for only six of them: `-MO(DE) <access>`, `-REPLICA <mode>`, `-VERBI(NT) <n>`, `-Y <path>`, `-ST(ATISTICS) TDRW` and the `-TS` switches. Eighteen others read a value too, without saying so. This adds it to each, checked against the argument parsing in `burp.cpp`:

```
    -BU(FFERS) <n>        override page buffers default
    -FIX_FSS_D(ATA) <charset> fix malformed UNICODE_FSS data
    -P(AGE_SIZE) <n>      override default page size
    -CRYPT <plugin>       crypt plugin name
    -FE(TCH_PASSWORD) <file> fetch password from file
    -PAS(SWORD) <password> Firebird password
    -SKIP_D(ATA) <regexp> skip data for table
    -USER <name>          Firebird user name
    ...
```

The layout follows the existing lines. Where a name and its value are too long for the column, they take one space, as `-TS_MAP(PING_FILE)` already does. Only message texts in `gbak.h` change.

## Testing

28 checks on the build's own `gbak -?` ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/gbak-usage-params)):
- the eighteen switches now name their value
- the switches that already did still do
- switches without a value gain nothing

On master 18 fail; with the change all 28 pass. No firebird-qa test pins this text. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
