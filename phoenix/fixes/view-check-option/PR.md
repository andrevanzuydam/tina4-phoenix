# Pull request draft - not posted

**Title:** Fix #1560 - error message issue on updating view defined with check option
**From:** `andrevanzuydam/tina4-phoenix:fix/view-check-option` (`4b82b8465d`) **into** `FirebirdSQL/firebird:master`

---

Fixes #1560.

When an insert or update breaks a view's WITH CHECK OPTION, the error names a constraint that doesn't exist: "Operation violates CHECK constraint  on view or table "PUBLIC"."V"", with an empty name and a double space. The check is a system trigger with no constraint of its own, so the name lookup in `ExceptionNode` comes back empty. With this change the message reads "Operation violates CHECK OPTION of view "PUBLIC"."V"".

- New message `check_option` (JRD 1028) with the same SQLCODE (-297) and SQLSTATE (23000), so code that catches the error by either sees no change. The SQL standard has its own SQLSTATE for this, 44000. I kept 23000 to avoid breaking existing handlers, but it's a one-line change if you'd rather follow the standard.
- `ExceptionNode::execute` raises it when the trigger has no constraint name. Table CHECK constraints always have one (`INTEG_n` when unnamed), so their message doesn't change.
- `Firebird.pas` gets `isc_check_option`.

## Testing

9 cases on the embedded engine ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/view-check-option)): update and insert through a view, a view over a view with its own CHECK OPTION failing on either level, and controls - named and unnamed table CHECK constraints, and inserts and updates that pass. On master 4 fail; with the change all 9 pass, and each error still carries SQLSTATE 23000 and SQLCODE -297.

firebird-qa, full suite on macOS arm64, compared with master on the same build tree. Two tests fail only with the change because they pin the old 6.0 text: `core_4315` and `functional/view/create/test_08`. Their update is on my firebird-qa fork ([fix/check-option-message](https://github.com/andrevanzuydam/firebird-qa/tree/fix/check-option-message)), and both pass with it on this branch. I'll open that PR in firebird-qa once this one is accepted. One more, `gh_9192`, is a CPU-time ratio. It failed once with the change and then passed twice on alternating reruns; master passed all three. The fork's CI builds Linux, Windows, macOS and Android green ([run](https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/47501088231)).

The new message is JRD 1028. My PR for #3129 also adds one as 1028, so whichever lands second needs 1029.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
