# Fix briefs

No fix code is written until there's a brief here and Andre has read it. Each brief covers one root cause and every open issue it closes: what the issue is, why it's worth fixing, the possible solutions, the plan, and the tests written first - red on today's build before the fix, green after.

| Brief | Issues | Status |
|---|---|---|
| [Why gpre reads quoted words as keywords in dialect 3](gpre-quoted-keywords.md) | #791 | **CI green** - `6c2136c3f3` on `fix/gpre-quoted-keywords`, [fork CI](https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/47127542344) green on all 23 jobs; waiting on Andre |
| [Why a parameter loses its type inside an expression](parameter-types-in-expressions.md) | #547, #5748, #6432 (#2251 already fixed) | **proven, PR drafted** - five commits to `e18c594953`; 45/45, firebird-qa matches master, CI 22/23 + local arm64 |
| [Why a remote profiler call hangs on macOS](remote-profiler-hang.md) | none open (gh_8176) | **fix green** - two commits to `e7a185deb3` on `fix/remote-profiler-hang`; fork CI running |
| [Why a deep expression crashes the server on Linux and macOS](deep-expression-crash.md) | #739 | **fix green** - `236902e3ee`; 9/9, no crash to depth 20,000; firebird-qa and CI running |
| [Why comparing two numbers of different scales overflows](numeric-compare-scale.md) | #567 | **fix green** - `d0138b91cb`; 15/15; firebird-qa and CI running |
| [Why nested parentheses use memory with the square of their depth](parser-trial-memory.md) | none upstream | **fix green** - `855d6cf410`; 14/14, 8,000 pairs 5.4 GB -> 29 MB; firebird-qa and CI running |
| Why the macOS build breaks on a newer Xcode | none yet - no upstream issue | candidate - findings in `../NOTES.md`, "First build from source" |

Code for each lands on `fix/<slug>`, cut from `master` with none of the playground files on it. Test scripts live beside the brief in `fixes/<slug>/` until they move into the fix branch or firebird-qa.
