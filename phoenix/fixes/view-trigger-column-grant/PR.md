# Pull request draft - not posted

**Title:** Fix #6491 - Presense of 'WITH CHECK OPTION' in a view DDL disallows UPDATE statement if user has been granted to update some (NOT ALL) columns of this view
**From:** `andrevanzuydam/tina4-phoenix:fix/view-trigger-column-grant` (`4e483868eb`) **into** `FirebirdSQL/firebird:master`

---

Fixes #6491.

For a view with triggers (CHECK OPTION creates two) `pass1Modify` builds two internal copies with `pass1ExpandView`: the view's OLD row into its NEW row (`mapView`), and the view's NEW row into the base table (`subMod`). Both assign every column, and pass 1 posts UPDATE privilege for the view's NEW fields they read, so a user granted UPDATE on some columns is refused at prepare for the others.

The change: assignments made by `pass1ExpandView` are marked `viewCopy`, and pass 1 of their source runs with `csb_validate_expr` set, as `mapView` does as a whole. Columns the statement sets are checked as before, and so are the base table's columns for the view's owner.

## Testing

8 cases ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/view-trigger-column-grant)) through the server with a non-privileged user: the issue's CHECK OPTION view and a view with a user trigger now update; SET of an ungranted column, no UPDATE grant, a CHECK OPTION violation and a view owner without the base table's columns are still refused; the plain view and INSERT are unchanged. On master 3 fail; with the change all 8 pass.

firebird-qa: the 27 tests with views and grants or CHECK OPTION (26 run) all pass, and the 59 that expect a "no permission" refusal (54 run) fail the same 1 test on master and with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
