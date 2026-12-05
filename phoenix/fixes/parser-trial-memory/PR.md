# Pull request draft - not posted

**Title:** Parser: share stack entries between nested trial-parse saves
**From:** `andrevanzuydam/tina4-phoenix:fix/parser-trial-memory` (`855d6cf410`) **into** `FirebirdSQL/firebird:master`

---

Nested parentheses make the parser use memory with the square of their depth: `select ((((...1...)))) from rdb$database` with 8,000 pairs peaks at 5.4 GB on macOS, and on Linux 7,000 pairs get the server killed by the OOM killer, taking every attachment with it. This keeps btyacc's trial-parse saves from copying the whole stack each time, so the memory grows linearly; what parses, and how, is unchanged.

## Problem

btyacc resolves the grammar's conflicts (167 shift/reduce, 10 reduce/reduce) by trial parsing: at a conflict it saves the parser stacks, tries one way and backtracks if needed. A conflict met while a trial is already running - each `(` here - starts a nested trial and saves a full copy of the stacks again, and every copy lives until the outermost trial is decided. 2,000 pairs peak at 388 MB, 4,000 at 1.4 GB, 8,000 at 5.4 GB, 16,000 at 20 GB.

On macOS most of it is compressed (the copies are mostly zeroed), so the server's RSS stays near 40 MB and hides it; `footprint` shows it. On Linux, gdb with the CI build's debug symbols puts the growth in `Parser::yyNewState` called from `parseAux`. btyacc generates identical tables on Linux and macOS - the platforms behave the same.

## Fix

In `btyacc_fb.ske`:

- A save stores only the stack entries above the lowest point the stack has reached since the enclosing save (a low-water mark, updated where the stack shrinks: reduce and error recovery). The entries below are the enclosing save's, unchanged since it was taken.
- Saves are reference counted, so a save outlives every save that shares its entries - also after a successful trial reverses the chain into `yypath` and frees it outermost first.
- Restoring a save walks the chain, copying from each save only the part it stores.

The live stack and the error-context copy are unchanged.

## Testing

| | master | this branch |
|---|---|---|
| macOS arm64, peak footprint, 2,000 / 4,000 / 8,000 pairs | 386 MB / 1.4 GB / 5.4 GB | 18 / 21 / 29 MB |
| macOS arm64, 16,000 / 32,000 / 64,000 pairs | 16,000: 3.9 s, 20 GB | 1 s / 45 MB, 2 s / 75 MB, 3 s / 133 MB |
| Linux arm64 (CI build, Docker, 3 GB limit), 7,000 / 32,000 pairs | killed by the OOM killer | 0.10 s / 0.73 s, no kill |
| statements that go through trial parses - scalar, parenthesised and nested subqueries, derived tables, a parenthesised query, a union in parentheses, `IN`/`EXISTS` with a parenthesised subquery, a syntax error | same results | same results |

firebird-qa, full suite on macOS arm64: master and this branch fail the same tests by name, apart from timing tests that flip with run order (`gh_9191` passed 6 of 6 when rerun on both). Unit tests pass. The fork's CI builds Linux, Windows, macOS and Android green: [https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/47487201163](https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/47487201163).

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
