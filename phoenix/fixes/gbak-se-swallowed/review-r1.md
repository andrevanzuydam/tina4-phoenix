# Review r1 - gbak-se-swallowed (fix/gbak-se-swallowed, #9228)

Diff reviewed: `git diff $(git merge-base origin/fix/gbak-se-swallowed upstream/master) origin/fix/gbak-se-swallowed`, one commit `23f10e6300`, +6 lines in `src/burp/burp.cpp` (`svc_api_gbak`, after the switch loop). Upstream has 5 commits since the merge base; none touch `burp.cpp`, so it applies cleanly.

## What the change does

`gbak()` routes to `svc_api_gbak()` whenever `Switches::exists(IN_SW_BURP_SE, ...)` sees `-se` anywhere in argv (burp.cpp:596), including in a value slot. In `svc_api_gbak()` the value-taking switches (`-par`, `-y`, `-role`, `-st`, ... at burp.cpp:316-336, and `-user`/`-pas` at 257-286) take the next argument without looking at it, so `-se` becomes a value, `service` stays empty, and `-se <svc>` stays in `isc_spb_command_line`. `Dispatcher::attachServiceManager` (why.cpp:6657) trims and passes the empty name on; the Engine provider accepts it (svc.cpp ctor does no name check outside DEV_BUILD), so the embedded service manager runs gbak again with the same command line. The fix throws msg 273 when `service` is empty after the loop. `BURP_error(..., true)` throws before `svc_handle` exists; the same throw is already used at burp.cpp:264 in this function, and `gbak()`'s catch handles it. No lifetime or fb_assert concern.

## Check against the list

1. **Every path.** All the swallowers end up caught: `-par/-y/-role/-st/-skip_data/...` (++itr), and `-user -se` / `-pas -se` (usr/pswd = "-se", service empty). `-verbint -se` already fails in `get_number`. Double `-se` (`-par -se -se svc`): the client gets a real service name, but forwards `-par -se` to the server, where the server's gbak goes through `svc_api_gbak` again with an empty name. With the fix that level stops with 273. Each level strips the `-se` it consumes, so recursion can't happen anywhere. Not tested, but it follows from the code: before the fix, an authenticated client could start this recursion **inside the server**, because `isc_spb_command_line` is accepted from remote clients (svc.cpp:289, 2900). The fix covers that path too, since the check is in burp. Worth one sentence in the PR (as a theory, unless you reproduce it).
2. **Threads/processes.** Only local state in `svc_api_gbak`. Nothing shared.
3. **Siblings.** `git grep "exists(IN_SW"` / `isc_spb_command_line` on upstream/master: only burp re-dispatches its own command line through the service manager. No sibling. (`run_service.cpp` builds a command line but does not parse `-se`.)
4. **Behaviour change.** `gbak -se "" ...` (empty service name given explicitly) worked on 4.0+ as "use the embedded service manager", with no recursion because `-se ""` is zeroed out of argv. It now fails with 273. 3.0 rejected it too (`service  is not defined`), and `-se " "` still works because `service` = " " is not empty. Minor; see nit N1. firebird-qa: `bugs/core_5939_test.py` pins msg 273 for a trailing `-se`. Unchanged, and the new error matches its text. The other `'-se'` users (core_6329, core_6000, core_6264, gh_8903 `-se svc -par 2`, core_5291, core_2251, gh_8241) all pass a real service name, so they are not affected.
5. **Style.** Fits the function: the same `BURP_error(273, true)` and comment form as burp.cpp:264-268. Tabs are right. See N1 and N2.
6. **Test.** `phoenix/fixes/gbak-se-swallowed/test.py` checks four swallowers (`-par/-y/-role/-st`) with a 5 s timeout, plus two controls (plain `-se`, `-par 2 -se`). Red on sd-base (4 still running and killed), green on gss-fix 6/6. It tests the fix. Missing: `-user -se` / `-pas -se` (a different code branch, 257-286), and the double `-se` case. Upstream will want a firebird-qa test, see N3.
7. **Upstream.** No PR for 9228, `svc_api_gbak`, "gbak recursion service", "gbak -se" or the msg text (the only hit, #6892, is an unrelated CORE-2383 improvement). Issue is open with no comments. Not fixed on upstream/master: the block at burp.cpp:330-345 there is unchanged.

## Findings

**N1 - nit - src/burp/burp.cpp:343-347 (comment and condition).** The comment says "No service name now means another switch took -se as its value", but an explicit `-se ""` also leaves `service` empty. A precise version tracks whether the loop actually handled `-se`:

```cpp
	bool seFound = false;
	...
				case IN_SW_BURP_SE:				// service name
					service = argv[itr];
					seFound = true;
					break;
	...
	// -se was taken as another switch's value ("-par -se svc"): stop, or the
	// service manager would run this command line again, -se included (#9228)
	if (!seFound)
		BURP_error(273, true);	// msg 273: service name parameter missing
```

This keeps `-se ""` as it was in 4.0+. If rejecting an empty name is wanted (it matches 3.0), keep `service.isEmpty()` and change the comment to cover both cases. Either is defensible. Pick one and say so in the PR.

**N2 - nit - message choice.** The issue asks for the swallowing switch's own error ("parallel workers parameter missing" for `-par`). 273 names the wrong switch for `-par -se svc`, though it is accurate for the `-se ... -se` view and is the same message core_5939 pins. A core developer may ask for the per-switch message. Doing that means checking every value in the skip branch for a leading `-` (role names and passwords can start with `-`, so that is riskier). Leave it as is, and say in the PR why 273 was chosen.

**N3 - nit - test coverage / firebird-qa.** Add `-user -se svc` (or `-pas -se`) to test.py, since it goes through a different branch. For upstream, offer a firebird-qa test in the style of `bugs/core_5939_test.py` (`gbak -b -par -se localhost:service_mgr db fbk` expecting msg 273). Run it through `subprocess.run(..., timeout=...)`, not `act.gbak`, so an unfixed build fails instead of hanging the suite.

No blockers or should-fix items.

VERDICT: merge as is
