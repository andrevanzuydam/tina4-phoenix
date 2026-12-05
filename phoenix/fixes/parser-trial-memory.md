# Why nested parentheses use memory with the square of their depth

Issues: none upstream - found while proving #739 on Linux
Build tested: upstream master `9ee1900666`, macOS arm64 and Linux arm64/x86-64 (CI builds in Docker)
Status: **fix green** - `855d6cf410` on `fix/parser-trial-memory`: 14/14 ([red](parser-trial-memory/red-2026-12-05.md), [green](parser-trial-memory/green-2026-12-05.md)); unit tests, firebird-qa and fork CI running. Fix first, the PR is the proposal; held with the others.

## The issue

`select ((((...1...)))) from rdb$database` costs memory with the square of the nesting. On macOS the server's peak footprint: 2,000 pairs 388 MB, 4,000 1.4 GB, 8,000 5.4 GB, 12,000 12 GB, 16,000 20 GB - most of it compressed by macOS, so RSS stays near 40 MB and hides it. On Linux (6 GB Docker VM) 7,000 pairs need about 4 GB and the OOM killer ends the server, taking every attachment with it.

Found with gdb on the Linux build (debug symbols from our CI): the memory is allocated in `Parser::yyNewState` called from `parseAux` - btyacc saving the parser stacks for a trial parse. The grammar has 167 shift/reduce and 10 reduce/reduce conflicts; btyacc resolves them by trying one way and backtracking. A conflict met while a trial is already running - each `(` here - starts a nested trial and saves a **full** copy of the stacks again, and all the copies live until the outermost trial is decided. btyacc generates identical tables on Linux and macOS (checked by generating both), so the platforms behave the same; macOS hides it.

## What we did

In `btyacc_fb.ske`: a save stores only the stack entries above the lowest point the stack reached since the enclosing save (the "low water" mark, kept up to date where the stack shrinks - reduce and error recovery); the entries below are the enclosing save's. Saves are reference counted, so one outlives the saves that share it - also after a successful trial reverses the chain for the replay and frees it outermost first. Restoring walks the chain. The live stack and the error-context copy are unchanged. No change to what parses or how.

## Tests

`parser-trial-memory/test.py`: peak footprint at 2,000 / 4,000 / 8,000 pairs on a fresh server each time, plus statements that go through trial parses - scalar and parenthesised subqueries, derived tables, a parenthesised query, a union in parentheses, `IN` and `EXISTS` with a parenthesised subquery, nested subqueries, arithmetic in parentheses, and a syntax error that must still be reported the same way.
