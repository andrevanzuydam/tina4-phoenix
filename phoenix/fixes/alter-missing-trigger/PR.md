# Pull request draft - not posted

**Title:** Fix #6197 - Altering non existing trigger with OLD. variable cause "Column unknown" instead "Trigger not found"
**From:** `andrevanzuydam/tina4-phoenix:fix/alter-missing-trigger` (`46ac8d5678`) **into** `FirebirdSQL/firebird:master`

---

Fixes #6197. Also fixes #8984 (ALTER TRIGGER of a missing trigger reported "Column unknown NEW.DUMMY"; now "Trigger ... not found").

`CreateAlterTriggerNode::checkPermission` raises "not found" only when it couldn't find a trigger type; when ALTER TRIGGER gives the type itself, a missing trigger goes unnoticed and its body is compiled without OLD/NEW, failing with "Column unknown".

The change: the lookup records whether the trigger exists, and a plain ALTER of a missing one raises "Trigger ... not found".

## Testing

7 cases through isql ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/alter-missing-trigger)). On master 1 fails (the issue's); with the change all 7 pass.

firebird-qa: the 117 tests altering or recreating triggers fail the same tests on master and with this change. Full suite: QA_RESULT. The fork's CI: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
