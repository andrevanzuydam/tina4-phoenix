# acl-name-case - review pack, round 1 (2026-12-07)

Issue: #8212. Branch `fix/acl-name-case`, tip `da108b535a` (pushed to origin, fast-forward from `39a051a916`). Proof: the branch's net diff applied onto master `427c899009` in slot s2 (the slot can't merge, see the slot notes). It also merges clean onto today's `upstream/master` `54936f761c` (`git merge-tree`), which since `427c899009` has one commit in `grant.epp`: `a2a5bd19d0` (#9265, merged today, see the review's suspicions below). Nothing posted upstream.

## Commits

- `39a051a916` Fix #8212 - Column update permissions works wrong in regard to object names case (round 0)
- `da108b535a` Shorten the check_string comment (r1 nit 1)

## Net diff (against the merge base `36fcb9c344`, 1 file, +3/-17)

```diff
diff --git a/src/jrd/grant.epp b/src/jrd/grant.epp
index 01aae3c7db..786533f268 100644
--- a/src/jrd/grant.epp
+++ b/src/jrd/grant.epp
@@ -1297,24 +1297,10 @@ static bool check_string(const UCHAR* acl, const MetaName& name)
  * Functional description
  *      Check a string against an acl string.  If they don't match,
  *      return true.
+ *      Names are compared exactly, as SCL does at access-check time (see #8212).
  *
  **************************************/
-	// JPN: Since Kanji User names are not allowed, No need to fix this UPPER loop.
+	const FB_SIZE_T length = *acl++;
 
-	USHORT l = *acl++;
-	const TEXT* string = name.c_str();
-	if (l)
-	{
-		do
-		{
-			const UCHAR c1 = *acl++;
-			const TEXT c2 = *string++;
-			if (UPPER7(c1) != UPPER7(c2))
-			{
-				return true;
-			}
-		} while (--l);
-	}
-
-	return (*string && *string != ' ') ? true : false;
+	return name.compare(reinterpret_cast<const TEXT*>(acl), length) != 0;
 }
```

`grant.epp` didn't change between the old base `36fcb9c344` and `427c899009` (`git diff --stat` empty, measured).

## Test first (Andre's order)

- No firebird-qa test for #8212 existed (`tests/bugs/gh_8212_test.py` missing; the two "8212" grep hits are datatype tests). I wrote [`gh_8212_test.py`](https://github.com/andrevanzuydam/firebird-qa/blob/fix/gh-8212-test/tests/bugs/gh_8212_test.py) on `fix/gh-8212-test` of our firebird-qa fork (`e09498b6`, pushed, no PR): isql, the issue's procedures P1 and "p1" run by a user with no table privileges, plus P1_OTHER and "p1_other" granted the opposite columns, which must each still be refused the other's column; then N1 and N2 are read back.
- Red on master `427c899009` (acl-m, port 3230), measured: `execute procedure p1` refused, N1 stays 1. Green on the fix (acl-gate, port 3231): `1 passed`.
- **Not a regression**, measured: the same script embedded in the official images (`phoenix/qa/old-red.sh`) fails the same way on 5.0.4.1812 and 3.0.14.33856 (P1 refused, N1 = 1). So it's a PR, not a bisect.
- Duplicates: `gh pr list --search 8212` none; `overlap.py acl-name-case` lists no open PR on the same code; `gh pr list --search "squeeze_acl"` finds #9265 (merged), a different bug in the same function.

## Review findings

| Finding | What I did |
|---|---|
| nit - comment: "(see #8212)" and a why, drop the second line | Taken: `da108b535a`, the comment is now "Names are compared exactly, as SCL does at access-check time (see #8212)." |
| nit - PR.md: say existing ACLs are corrected only when the table's privileges are next rebuilt; fill QA/CI placeholders | Taken: one sentence in PR.md under "Not covered" (read in source: `save_field_privileges` rebuilds the relation's ACL from `RDB$USER_PRIVILEGES` during the DFW of a GRANT/REVOKE on it - not measured with an upgraded database). QA line filled with today's subset; CI placeholder left for Andre (the fork's CI hasn't run on `da108b535a` yet). |
| suspicion - `squeeze_acl` has no `case id_package` (BUGCHECK 293) | Fixed upstream today by #9265 (`a2a5bd19d0`, after BASE). Our branch merges clean with it, and its new `id_package` case calls `check_string` too, so package grantees get the exact comparison as well (read in source, not measured). Nothing to do here. |
| suspicion - control break in `save_field_privileges` ignores `RDB$USER_TYPE` (user X and role X merged) | Out of scope, as the review says. Not reproduced; left as a probe for its own issue. |

## Red / green on `427c899009`

- test.py (6 cases), [red-2026-12-07.md](red-2026-12-07.md): **4/6** on master - `8212-procedure-P1` and `user-JOE-n1` refused. [green-2026-12-07.md](green-2026-12-07.md): **6/6** on the fix. Measured.
- firebird-qa `gh_8212_test.py`: FAILED on master, passed on the fix. Measured.
- Unit tests (`make run_tests`) on the fix: "No errors detected".

## QA comparison

The review changed a comment only, and upstream didn't move `grant.epp` between the old base and `427c899009`, so no full-suite pair this round. The 147 GRANT / REVOKE / permission / ACL tests (`phoenix-qa-runs/lists/acl-tests.txt`) on both engines today, in parallel, own ports:

| | master `427c899009` (acl-m) | fix (acl-gate) |
|---|---|---|
| Result | 6 failed, 133 passed, 4 skipped, 12 deselected | 6 failed, 133 passed, 4 skipped, 12 deselected |
| Failing | core_4731, core_5269, core_5995, gh_0310, gh_7186, gh_8057 | the same 6 |

No test fails only with the fix, nor only on master (measured, `diff` of the failing lists). Round 0's subset failed 5 of these on the fix at `36fcb9c344`; core_5995 is new, and fails on master today too, so it isn't the fix. The earlier full-suite run on the fix (`phoenix-qa-runs/acl-fix-full.log`, 82 failed / 2969 passed, base `36fcb9c344`) stands, at its older base.

## Metrics and Carbonah

Our CLI client's metrics command doesn't parse the `.epp`, so as for the other gpre fixes I measured the generated `temp/Release/jrd/grant.cpp` from slot m (master) and slot s2 (fix). Carbonah on the `.epp` and the generated C++.

| `grant` (generated C++) | master | fix |
|---|---|---|
| Lines (`.epp` / `.cpp`) | 1,320 / 3,104 | 1,306 / 3,090 |
| Functions | 14 | 14 |
| Average complexity | 14.14 | 13.79 |
| `check_string` complexity / lines | 6 / 18 | 1 / 5 |
| `squeeze_acl` complexity / lines | 54 / 162 | 54 / 162 |
| Offenders | 17 (8 duplication, 6 complexity, 1 each low maintainability, large file, no test reference) | the same 17 |
| Duplicate blocks / lines | 8 / 765 | 8 / 765 |
| Carbonah | 0 findings | 0 findings |

No new offender. All measured.

## PR text

See [PR.md](PR.md).
