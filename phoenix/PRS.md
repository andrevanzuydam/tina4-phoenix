# Pull requests to upstream

Every fix that's heading for FirebirdSQL/firebird, from fork branch to merged. `phoenix/prs.sh` checks the live state - fork CI, firebird-qa, and our open and closed PRs upstream - so this page only has to hold what a script can't know: the decisions and the links.

Nothing in the "Upstream" columns is posted until Andre has read it.

| Fix | Issues | Branch (tip) | Fork CI | firebird-qa | Issue comment | Upstream PR | State |
|---|---|---|---|---|---|---|---|
| [gpre quoted keywords](fixes/gpre-quoted-keywords.md) | #791 | `fix/gpre-quoted-keywords` (`6c2136c3f3`) | [green, 23/23](https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/47127542344) | [baseline run](https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/47306377351) (doubles as #791's) | drafted on `triage/791` | drafted in [PR.md](fixes/gpre-quoted-keywords/PR.md) | **waiting on Andre** to post |
| [Parameter types in expressions](fixes/parameter-types-in-expressions.md) | #547, #5748, #6432 | `fix/parameter-types-in-expressions` (`c5cb00f3d9`) | [running](https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/47305212933) | after CI is green | - | not drafted | **testing** - CI, then firebird-qa against the baseline |

## Other upstream repositories

An issue needs no fork; a pull request does. Fork only when we send the first one, as a plain fork - the playground stays in tina4-phoenix.

| Repo | What | Draft | Posted | State |
|---|---|---|---|---|
| FirebirdSQL/firebird-qa | Plugin crashes on pytest 9 after the first test | [upstream/firebird-qa-pytest-9.md](upstream/firebird-qa-pytest-9.md) | - | **waiting on Andre**; needs our pinned run's link first |

## How a fix moves

1. **testing** - fork CI on every platform, then firebird-qa compared with the baseline run on `master`'s engine.
2. **waiting on Andre** - comment and PR drafts ready, nothing posted.
3. **posted** - the issue comment first, then the PR. Add both links here.
4. **in review** - check with `phoenix/prs.sh`; answer review comments on the fork branch, push, CI again.
5. **merged** or **closed** - note the outcome and what the maintainers said in `NOTES.md`.

## Log

- 2026-12-04 - #791: fork CI green (Android library job re-run once after Maven Central answered 429). Drafts fixed: the comment now has the silent `"READY"` case and says a fix is coming.
- 2026-12-04 - parameter types: four commits, 42/42 tests, unit tests green; fork CI and the firebird-qa baseline started.
- 2026-12-04 - firebird-qa: the first baseline run stopped after 1 test - firebird-qa's plugin 0.20.2 crashes on pytest 9.2. Pinned pytest below 9 in the fork's `qa.yml` (on `phoenix` only, never on a `fix/` branch) and restarted the baseline. Candidate report for FirebirdSQL/firebird-qa, Andre reads it first.
