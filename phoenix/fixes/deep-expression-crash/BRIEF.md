# Why a deep expression still takes the server down, and two ways to stop it

A statement nested deeply enough will run the server thread out of stack on Linux and macOS, and the whole process goes down with every attachment on it. We've built a guard that raises "Stack overflow" before that happens, and it holds for the shapes in the issues, but three rounds of review kept finding other recursive paths, and one of them now hangs where master crashes. Before going further I'd like to ask which design you'd accept: a guard at each recursive site, or one depth limit set when the BLR is parsed.

Issues: #739 (its duplicate #6467), #6763, #7585. Nothing here is posted yet; it's written for firebird-devel or the issue.

## What happens today

When a statement like `select 1+1+...+1 from rdb$database` arrives, DSQL will build a tree with one node per operator, and every later step will walk it recursively: DSQL pass, BLR generation and parsing, pass1, pass2, the optimizer and evaluation. If the tree is deep enough, one of those walks will reach the end of the thread's stack and the process will die on the guard page. On Windows the SEH frame from #8255 turns that into an error during prepare and compile. On Linux and macOS nothing catches it.

How deep is "deep enough" depends on the thread's stack, read in source and measured: Firebird gives its own threads 4 MB on macOS (`ThreadStart.cpp`), while Linux threads take glibc's default, 8 MB on the machine here, so Linux goes about twice as deep.

## Every crash path measured so far

Release builds, SuperServer, macOS arm64 and Linux arm64 (Ubuntu 24.04, clang). "Master" is the deepest statement that works on upstream master `cfe5b4e429`; one term deeper, it crashes. "Fix" is the deepest that works with the guard; one deeper, it raises the error. Depths are binary-searched with `limits.py`.

| Shape | Minimal repro, n terms | macOS master / fix | Linux master / fix |
|---|---|---|---|
| sum | `select 1+1+...+1 from rdb$database` | 16,403 / 16,405 | 32,716 / 32,718 |
| concat (fails while running) | `select char_length('a' \|\| ... \|\| 'a') from rdb$database` | 3,648 / 3,649 | 7,375 / 7,377 |
| nested CASE | `select case when 1 = 1 then ... 1 ... else 0 end from rdb$database` | 8,200 / 8,201 | 16,357 / 16,357 |
| nested COALESCE | `select coalesce(null, coalesce(null, ... 1)) from rdb$database` | 9,720 / 9,721 | 19,387 / 19,387 |
| nested ABS | `select abs(abs(... 1)) from rdb$database` | 6,905 / 6,905 | 14,146 / 14,147 |
| AND chain | `select count(*) from rdb$database where 1 = 1 and ... and 1 = 1` | 9,049 / 9,049 | 18,049 / 18,049 |
| OR chain | `... where 1 = 0 or ... or 1 = 1` | 14,578 / 14,580 | 30,789 / 30,791 |
| GROUP BY | `select <sum> from rdb$database group by <sum>` | 13,119 / 13,120 | 26,170 / - |
| ORDER BY | `select 1 from rdb$database order by <sum>` | 16,403 / 16,405 | 32,717 / - |
| CHECK | `recreate table t (a int check (a+...+a > 0)); insert` | 16,397 / 16,399 | 32,710 / 32,712 |
| PSQL body, run | `create procedure p returns (r bigint) as begin r = <sum>; suspend; end; select r from p` | 16,359 / 16,361 (r3) | 32,673 / - |

A dash means it wasn't measured on that build. Where the fix gets one or two levels further than master, the guard raises the error first; nothing that works on master stops working on a server thread.

The guard sits at the places the recursion passes through: `doDsqlPass`, `PASS1_set_parameter_type`, `PASS1_node_match`, the DSQL visitors, `DsqlDescMaker::fromNode`, `GEN_expr`, `PAR_parse_node`, `doPass1`, `doPass2`, `EVL_expr`, and the semi-join search over AND chains (`findPossibleJoins`, `findDependentBooleans`). Each review found sites the earlier version missed: r1 found the AND chain and GROUP BY, r2 found computed columns and expression indexes in DDL, which crashed at 40,000 terms on macOS.

### Still open with the guard (all measured by review r3 unless it says otherwise)

- **OR over an indexed column** - the real shape of #6763 and #7585. `select ... from t where id = 1 or id = 2 or ...` crashes both builds, master at 10,466 terms and the fix at 10,548, in `Retrieval::matchOnIndexes`, which isn't guarded.
- **AND/OR/NOT evaluation** isn't guarded. A function holding a 10,000-term OR, called deep inside a concat chain, crashed the fix at about 3,300-3,600 levels.
- **Nested derived tables** - `select count(*) from (select 1 x from (... rdb$database) d) d` - crash both, master at 1,816 levels and the fix at 1,831.
- **Nested views** crash master in `CREATE VIEW` at about 490 levels on macOS and 990 on Linux (measured by me); not measured with the fix.
- Not a stack problem, but found on the way: 10,000 nested parentheses run the Linux server out of memory (5.3 GB, killed by the OOM killer), fixed or not.

### The hang - B1

An expression index with 16,400 terms is created fine. An insert into its table then never returns with the fix, where master crashes. Review r3 measured it twice, and my own sweeps hit it on macOS and on Linux: the step didn't come back for over an hour. Embedded, the insert reported "Error during savepoint backout - transaction invalidated / Stack overflow" and isql never exited.

**Theory, not traced yet:** inserting the key raises the stack error, so the savepoint is undone; undoing it will evaluate the same expression again to find the key to remove, that overflows again, the transaction is invalidated, and the cleanup then waits forever. A crash is bad, but fbguard brings the server back; a hang leaves nothing to recover. Any guard design has to keep the error out of undo, backout and garbage collection, or stop the expression being stored in the first place.

## The two designs

**1. A guard at each recursive site** (what the branch does). Each thread notes where its stack ends; a check at the recursive entry points compares the current frame with that and raises `isc_exception_stack_overflow`, the same HY001 error Windows gives through #8255.

- It needs no number: the limit is whatever the stack really holds, so a statement that works on master still works.
- It only covers the sites it's put in, and they keep turning up - seven so far, two still open, and an unknown number in code nobody has walked with a deep tree.
- The frame sizes change with the compiler and the platform, so a site that's safe on arm64 clang may not be on x64 gcc. `__builtin_frame_address(0)` may force a frame pointer on targets built without one (read in source).
- B1 still has to be designed out: no check during undo, or refuse the expression when it's stored.

**2. One depth limit when BLR is parsed.** `PAR_parse_node` counts how deep it is, and refuses anything past a fixed number with an error. Every later walk - pass1, pass2, the optimizer, evaluation, undo - works on a tree that's already known to be shallow enough.

- One place covers every site, including the ones nobody has found, and B1 can't happen, because the deep expression is refused when it's compiled, long before it's evaluated during undo.
- The number is arbitrary. It has to fit the deepest walk on the smallest stack Firebird supports, so it'll be well under what Linux handles today: a statement that works now at 30,000 terms would start failing at the limit.
- Stored objects deeper than the limit - a view, a computed column, a procedure created on an older version - would stop loading. That needs an answer before anyone picks a number: a configuration setting, or a limit only for new DDL with old objects loaded as they are.
- DSQL builds its own tree before any BLR exists, so a DSQL-side count is needed too, or the crash moves into DSQL.

## What the 32 KB reserve measured

The guard keeps 32 KB of stack for raising and unwinding the error, and threads the engine starts get 32 KB more stack to cover it.

- On server threads every shape reaches master's depth or one or two levels more (table above).
- Threads the engine doesn't start keep their own stack size and give up the 32 KB: on the main thread of embedded isql on macOS a sum stops at 32,510 terms against master's 32,637, about 0.4% less. The engine can't tell its threads from the application's, because each module keeps its own copy of the per-thread `ThreadSync` record (read in source, and measured: marking threads in `Thread::start()` left the engine's guard blind).
- On a debug build (Linux arm64, gcc, `--enable-developer`) the error is raised cleanly inside the 32 KB for every case that reaches it. The only assert, `length < MAX_USHORT` in `DdlNodes` for a 40,000-term computed column, is master's own: the master debug build hits it on the same statement.
- The cost on `EVL_expr` is six instructions - two loads, two compares, two branches - with the frame size unchanged (read in the generated code by review r3). A timing on a shared machine couldn't separate it from noise.
- An earlier 256 KB reserve cost embedded threads 1,022 terms, 3.1%.

## Where it lives

- Engine branch: `andrevanzuydam/tina4-phoenix:fix/deep-expression-crash`, tip `86ac1d2b48`, upstream master `cfe5b4e429` merged in at `3b21f02333`.
- firebird-qa test: `andrevanzuydam/firebird-qa:fix/gh-739-test`, `1483434d`, `tests/bugs/gh_739_test.py` (isql; a 200,000-term sum, 50,000 nested CASE, a 200,000-term OR chain and a 200,000-string concat must each fail with "Stack overflow", then a 1,000-term sum must still work). It doesn't cover the open shapes above yet.
- Scripts, results and the three reviews: [GATE-2026-12-09.md](GATE-2026-12-09.md), [gate/](gate/), [review-r1.md](review-r1.md), [review-r2.md](review-r2.md), [review-r3.md](review-r3.md).

Essentially, the guard works where it's placed, and the question for the core team is whether they'd rather keep placing guards, with the hang designed out, or set one limit at parse time and decide what happens to the objects already stored deeper than it.

Prepared with help from Claude (AI); I ran and reviewed the tests and results.
