# Research log

Findings are marked **measured**, **read in source/docs**, or **theory**. Only the first two count as facts.

## 2026-12-03 - Should we fork at all?

**The original idea:** a reinvigorated Firebird with namespace read/write segments, high concurrency and the small footprint kept.

**What Firebird 6 already has** (read in the v6 roadmap and the shipped docs):

- SQL schemas, #1113, done.
- Tablespaces, #1055, done. Each tablespace is its own page space with its own page inventory pages (PIP) and change-tracking pages; only the header page stays in the main file (`doc/README.tablespaces`, "DETAILS").
- Shared metadata cache, #7954, done.
- Building an index without blocking writes, #7967, done.
- Read-only replicas through built-in replication since Firebird 4.

**Release state:** 6.0 alpha in progress, beta Q2 2027, final Q4 2027.

**Footprint** (measured on this Mac):

| Install | On disk |
|---|---|
| Firebird 5.0.4 | 78 MB |
| Firebird 6.0 snapshot | 82 MB - engine 11.9 MB, client 2.8 MB, tools 13 MB, ICU about 34 MB |
| Postgres 16.15 (Homebrew) | 77 MB, plus a separate ICU of 78 MB it links to |
| Postgres 19.0 (Homebrew) | 86 MB, plus the same separate ICU |

Compressed downloads (read from GitHub releases): Firebird 2.5.9 Windows embedded 4 MB, 3.0.14 Linux 8 MB, 4.0.0 Linux 18 MB, 5.0.4 Linux 17 MB. The size more than doubled at version 4; that lines up with bundling full ICU and time zone data, but we haven't checked the 4.0 release notes to confirm it.

**Flushing on macOS** (read in source): Firebird opens database files with `O_DSYNC` when forced writes are on (`src/jrd/os/posix/unix.cpp`). Postgres 19 defaults to `wal_sync_method = open_datasync`, also `O_DSYNC`. Neither uses `F_FULLFSYNC`, so "durable" on this Mac means durable as far as the drive's cache, for both.

## The gaps left

1. **Shared write hot spots (theory).** Writers in different schemas still share the header page, the transaction inventory pages (TIP), the lock manager and the commit flush. The benchmark is built to find out whether that actually stalls them.
2. **Commit path (theory).** No write-ahead log means no group commit. If durable runs fall far behind unsynced runs on Firebird and not on Postgres, this is the gap.
3. **Read-only segments (read in docs).** `RDB$TABLESPACES` already has `RDB$READ_ONLY` and `RDB$OFFLINE` columns marked "reserved for future". Upstream has the slot, not the feature.
4. **Namespace-to-segment binding (read in docs).** "Default tablespaces at the database or schema level" is item 6 under the tablespace README's plans. That's the namespace segment idea, already on upstream's list.
5. **Footprint (measured).** ICU is the biggest single piece. A trimmed ICU data file is the cheapest win.
6. **Drivers.** Jaybird doesn't support Firebird 6 yet, and PHP's `ibase_*` extension is unbundled and has to be built by hand.

## Upstream's view of AI-assisted work (read in issues and PRs)

- No contributing guide, no AI policy, no PR template in the repo.
- The core team uses AI themselves: Dmitry Yemanov posted an "[AI review note]" on #9399; Pavel Zotov's QA tests for #9154 were "implemented by AI".
- AI-assisted bug reports get fixed. Yemanov's rule from #9192: start every AI report with a short summary.
- The pushback is about volume and verbose text: Alex Peshkov on #9160 and #9165, Adriano dos Santos Fernandes on #9191, Dimitry Sibiryakov on #8930 asking whether an undiscussed PR came from AI, Mark Rotteveel on #8809.
- An AI-assisted code PR, #9329, is open with no reply yet. There's no precedent for one being merged.

## Decision

Don't fork as a product. Use this repo as a playground, help upstream with issues first (oldest to newest), and take proven ideas to firebird-devel. The writer-scaling benchmark is paused with both servers configured; it's the evidence for gaps 1 and 2.

## 2026-12-03 - Grouping fixes by root cause

Andre asked for one logical solution per root cause rather than one fix per ticket. Two briefs in `fixes/`: gpre quoted keywords (#791 - four symptoms, four code sites; the tests found the fourth) and parameter types in expressions (#547, #5748, #6432; #2251 already fixed). Searching the tracker for each cause turned up the related issues; each one was checked on the snapshot before being folded in.

## 2026-12-03 - First build from source on this Mac

**Measured:** upstream `master` at `182205ff3e`, build 2535, in its own worktree (`/Users/mac/projects/tina4-phoenix-master`). About 4 minutes from configure to passing unit tests (119 + 35 + 8 cases, no errors) once vcpkg's libc++ was built. `isql -z` and `gpre -z` report `UA-T6.0.0.2535 Firebird 6.0 Initial`; the engine plugin is 11.9 MB, as in the snapshot. Script: `build/macos.sh`.

**What upstream documents - and we followed exactly:** `doc/README.build.macosx.md` (56 lines) matches the CI job step for step - the vcpkg submodule, `brew install automake autoconf-archive cmake libtool ninja`, `LIBTOOLIZE=glibtoolize LIBTOOL=glibtool`, `./autogen.sh --with-builtin-tommath --with-builtin-tomcrypt`, `make`, `make tests`, `make run_tests`.

**What it doesn't say - found the hard way:**

- No supported Xcode or compiler version. CI pins `macos-15`; this Mac runs Apple clang 21.
- vcpkg's libc++ port builds a whole Clang from LLVM 19 to get libc++, and LLVM 19's `HexagonRDFOpt.cpp` no longer compiles against Apple clang 21's headers.
- configure carries on when a vcpkg port fails, so the first build died 30 minutes later with a misleading `'string' file not found`.

**What we made up - local only, never on a fix branch:** the port's `build.sh.in` builds just the runtimes from LLVM's `runtimes` folder with Apple's compiler (LLVM's documented method, not Firebird's), and git is told to ignore that file (`git update-index --skip-worktree`). Our build therefore isn't byte-for-byte upstream's: libc++ came from a different compiler. Theory: it doesn't matter for scanner or SQL-compiler fixes. The proof is the fork's CI, which builds every `fix/` branch with upstream's unchanged recipe.

**Our own choices, not steps upstream needs:** the separate worktree, `nohup` with a logged Terminal tab, `nice 10`, 8 jobs, and a check that stops the script right after configure if libc++ is missing.

**For upstream:** no issue mentions the Xcode break (checked 2026-12-03; the port was last changed in #8285). Candidate brief: state the tested Xcode, make configure fail when a vcpkg port fails, and build the libc++ port's runtimes without Clang.

## 2026-12-03 - Fork CI on the #791 fix

**Found:** GitHub doesn't run workflows on a fork until the owner presses "I understand my workflows, go ahead and enable them" on the Actions tab, once. Until then pushes queue nothing and say nothing.

**Measured:** [run 47127542344](https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/47127542344), upstream's unchanged `main.yml` on `fix/gpre-quoted-keywords`: 22 of 23 jobs green on the first attempt - Linux x64/x86/arm64/arm32, Ubuntu clang, Alpine, Windows x64/x86/arm64 and Docker, macOS arm64/x64, every Android build, the source bundle. `build-android-aar` failed before compiling anything: Gradle fetched its plugin's dependencies from Maven Central and got 429 Too Many Requests. Re-running only that job passed. About three hours for the whole matrix.

**Our choice:** a 429 from a package mirror is the runner's problem, not the change's; re-run the failed job once and record it, never edit the workflow for it.

## 2026-12-04 - What the #791 pull request carries

**Our choice (Andre):** a pull request carries every fix it mentions. Checked: `fix/gpre-quoted-keywords` is the one commit `6c2136c3f3` (`gpre.cpp`, `msc.cpp`), and every failure the text lists passes on that branch's build. The test programs stay as a link to the fork for now, not a firebird-qa pull request.

## 2026-12-04 - The parameter-types fix

**Our choice (Andre):** fix first and let the pull request be the proposal, built from patterns the SQL compiler already uses, instead of asking the maintainers before any code.

**Measured:** red on `master`, 23 of 23 cases fail, 16 controls pass. Four commits on `fix/parameter-types-in-expressions` (`c5cb00f3d9`): 42 of 42 pass, unit tests green. [Fork CI](https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/47305212933) started.

**Found:** a parameter typed twice isn't overwritten. `ParameterNode::setParameterType` merges the old and new types once `par_node` is set. The first patched run changed `WHERE n * ? > 5` from `INTEGER` to `NUMERIC(10,2)`, and only a control caught it. The sibling type is now provisional - `par_desc` set, `par_node` left unset - so the outside type replaces it.

**Found:** `make` on an arithmetic node is called early by `CAST` and `COALESCE` (`DsqlDescMaker::fromNode` in their `dsqlPass`), before any outside type arrives. An untyped operand now gives an untyped result rather than an operator error, so those early calls can't fail.

**Not covered:** firebird-qa hasn't been run against the change. Upstream's `qa.yml` runs the suite on a CI artifact by hand; it's the obvious next check.

## 2026-12-04 - firebird-qa on the fork

**Measured:** upstream's `qa.yml`, dispatched on the fork for `fix/gpre-quoted-keywords`, collected 3,236 tests, ran 1, and stopped with a pytest INTERNALERROR: `_pytest/terminal.py` `_locationline` - `'str' object has no attribute 'path'`, called from `firebird/qa/plugin.py:268` (`pytest_runtest_logreport`). The Docker image installs firebird-qa 0.20.2 with the newest pytest, 9.2.0, and the plugin passes a string where pytest 9 expects a node id object.

**Our choice:** pin `pytest<9` in the fork's `qa.yml` by editing firebird-qa's Dockerfile after checkout. Only on `phoenix`, never on a `fix/` branch.

**Candidate for upstream:** report it to FirebirdSQL/firebird-qa (or pin pytest in its `pyproject.toml`) - upstream's own `qa.yml` should hit the same crash. Theory until we see one of their runs.

## 2026-12-04 - firebird-qa on this Mac

**Our choice (Andre):** run firebird-qa locally instead of waiting on GitHub. `phoenix/qa/qa.sh` sets a built engine up like firebird-qa's Docker image (`docker/setup.sh`) and runs the suite with `docker/run.sh`'s arguments. Engines: `master` `182205ff3e` on 3061 and the parameter-types fix `c5cb00f3d9` on 3062, both in `~/projects/phoenix-engines`, built from the same tree; confirmed with our own tests (25 failures on `master`, 42/42 on the fix).

**Measured:** the first full run on `master` stopped at test 551 of 3,235 - pytest itself segfaulted in `firebird/driver/fbapi.py` `isc_event_block` (test `core_3095`, database events). The runner printed "exit 0" because it read `$?` after an `echo`; fixed.

**Measured (later the same day, was a theory):** `isc_event_block()` is variadic in C, and firebird-driver calls it through a ctypes prototype with fixed argument types. On Apple's arm64 the variadic arguments go on the stack, fixed ones in registers, so the client library reads garbage. On Linux x64 they travel the same way, which would explain why nobody upstream has hit it. Settles with a five-line script that registers one event against any server on this Mac. Candidate fix for FirebirdSQL/python3-driver, the fork-and-fix way.

**Our choice:** both event tests (`core_3095`, `core_5210`) are left out of local runs on both engines; they have nothing to do with parameter typing.

## 2026-12-04 - The firebird-driver event fix

**Measured:** called directly, the driver's way of calling `isc_event_block(..., b'phoenix')` builds a buffer with no name in it (Python 3.14: pointer bytes) or segfaults (3.12). Called as variadic - `argtypes` to the three fixed parameters, names after them - it builds `\x01\x07phoenix` plus the count. One name crashes, several mean the events never arrive. On Linux arm64 and x86-64 (Docker, `firebird-embedded` 5.0) the old code works, so it's specific to Apple's arm64 convention.

**Found:** Apple's system libffi (Homebrew's Pythons: 3.11, 3.14.8, 3.15) fails `ffi_prep_cif_var()` when the last fixed argument is narrower than `int`; uv's Pythons, which bundle libffi, accept it. So the count is declared `c_int`. CPython's `callproc.c` is the same in 3.11 and 3.12 - the difference is the libffi.

**Found:** the driver's `test_nbackup` (and `test_nrestore`, which calls it) hang on this Mac with a Firebird 6 client against Firebird 5, with or without the change; pytest's signal timeout can't interrupt them, `--timeout-method thread` can.

**Fork:** andrevanzuydam/python3-driver `fix/macos-arm64-event-block` (`b17ddda7`). Driver suite before and after: 178 passed, 2 skipped, the same 5 environment failures.

## 2026-12-04 - A hang in firebird-qa on this Mac: gh_8176

**Measured:** the local run on `master` `182205ff3e` stopped at test 1,750, `tests/bugs/gh_8176_test.py` - a remote profiling session (`rdb$profiler.start_session` on another attachment). pytest sat at 0% CPU for almost an hour; pytest-timeout's signal method didn't fire, plain `kill` didn't stop it, and the SuperServer process had to be killed with `-9` too. The test's notes say this exact hang was fixed in 2024 (#8176, the profiler IPC); on this Mac, with unpatched master, it's back or was never fixed for macOS. Reproduced and fixed the same day - see `fixes/remote-profiler-hang.md`: `IpcSharedSignal::wait()` ignored its timeout, and `~IpcMessageReceiver` destroyed the signals while a sender could still be waiting on them.

**Our choice:** left out of local runs on every engine (`qa.sh`), and `phoenix/qa/finish-example.sh` (the script that ran) adds a watchdog: no output for 15 minutes means the stuck test is recorded in `hangs.txt` and pytest killed. `master` resumed from test 1,750 instead of starting again.

## 2026-12-04 - firebird-qa found a regression in the parameter-types fix

**Measured:** local firebird-qa, first 1,749 tests on both engines: `master` 51 failing, the fix 53. Failing only with the fix: `core_4880` (a timing ratio, 0.50 against its threshold), `gh_7188` (memory ratio 1.004 against 1.003) - both noise - confirmed by reruns, see `fixes/parameter-types-in-expressions/qa-2026-12-04.md` - and **`core_6108`**, a real regression: `test_proc('2019-' || COALESCE(?, 1) || '-01')` failed with "Datatypes are not comparable in expression". The procedure's TIMESTAMP reached the `?` through `||` and the new COALESCE forwarding. Failing only on `master`: `gh_6875`.

**Fixed:** `e18c594953` - COALESCE takes an outside type only of the same kind as its items (or when they have none). Our tests gained `c-core-6108`: master passes it, `c5cb00f3d9` fails it, `e18c594953` passes; 43 of 43.

**Found:** after a hung server is killed, firebird-qa's `--max-errors 5` marks every remaining test SKIPPED ("Skipping: 5 consecutive errors", often shown with no reason) - they never ran. Resume by position, not by result lines.

## 2026-12-04 - Nested parentheses cost quadratic time (and memory on Linux)

**Measured:** while proving #739 on Linux, 10,000 nested parentheses (`select ((((...1...)))) from rdb$database`) made the Linux arm64 server (CI build, Docker, 6 GB VM) grow to 5.3 GB and get killed by the OOM killer - with and without the #739 fix. On macOS memory stays flat but time is quadratic: 8,000 pairs 0.7 s, 16,000 pairs 3.9 s. Not a stack problem; a separate root cause. **Candidate** - check for an upstream issue, then find where the parser or DSQL does O(n) work per level.

**Measured, 2026-12-05:** no upstream issue found. Linux (CI builds in Docker, both arm64 and x86-64): memory flat (~28-100 MB) and time roughly linear up to 6,000 nested pairs, then at 7,000 memory jumps past 3 GB within two seconds and the OOM killer ends the server - a cliff, not a curve. macOS arm64: fine to 16,000 with flat memory. Ruled out: `char` signedness (x86-64 fails the same way) and 16-bit state numbers (`Yshort` is `int`). A sample on macOS puts all the time inside `Parser::parseAux()` (btyacc's loop; the grammar has 167 shift/reduce and 10 reduce/reduce conflicts, resolved by trial parsing that copies the parse stack). Later the same day (Andre allowed gdb): the backtrace put the growth in `Parser::yyNewState` from `parseAux` - nested trial-parse saves, each a full stack copy. Not Linux-only: macOS's peak footprint is quadratic too (8,000 pairs 5.4 GB) and its memory compressor hides it from RSS. btyacc generates identical tables on both. Fixed on `fix/parser-trial-memory` - see `fixes/parser-trial-memory.md`.

## 2026-12-05 - Nine issues closed out, two more fixes, one design question

**Posted:** nine close-out comments on Andre's go-ahead (#735, #774, #1057, #724, #813, #582, #1275, #2251, #4581), each rerun on master `9ee1900666` the same morning. Links in `PRS.md`.

**Fixed and proven locally** (held, no upstream PR yet):
- **#567** - comparing exact numerics of different scales overflowed in `CVT2_compare`'s int64 case; now compared through `Int128`. 15 tests, 11 red on master. CI 23 of 23. `fixes/numeric-compare-scale.md`.
- **#1497 (dup #4455)** - a constant DEFAULT is now converted to its column, domain or parameter type when it's defined, so `date default ''` fails the DDL instead of every insert. 49 tests, 18 red on master. A backup with bad defaults still restores, because gbak writes stored defaults directly (measured). `fixes/default-type-check.md`.
- **#1560** - a view's WITH CHECK OPTION violation named an empty constraint ("CHECK constraint  on view"); new message `check_option`, same SQLSTATE and SQLCODE. 9 tests, 4 red on master. Two firebird-qa tests pin the old text and are updated on our firebird-qa fork (`fix/check-option-message`). `fixes/view-check-option.md`.

**One brief for two issues:** #1739 (a procedure's parameters change under its caller; the backup then won't restore) and #1496 (a procedure keeps a column's old default) are the same gap - a change doesn't reach what's compiled against it. The engine already rechecks dependents for domain changes (`MET_change_fields`, `dfw_arg_check_blr`); routine changes don't. That's a design choice for firebird-devel, not a quick PR: `fixes/stale-dependents.md`.

**Found:**
- Adding an engine message means `impl/msg/jrd.h` (next number) and `src/include/gen/Firebird.pas` (the `isc_` constant, 335544320 + facility offset), as upstream's recent commits do.
- A fix that changes message text will break the firebird-qa tests that pin it; search `tests/` for the old text before the run and fix them on our firebird-qa fork in the same breath.
- Batch 4 triage (`triage/LOG.md`): #1625, #1916 and #2243 don't reproduce; #1509 (ROWS messages) needs the parser's ROWS-to-FIRST/SKIP rewrite changed first; #1923 is down to a naming choice.

## Plan

- [x] Fork as `andrevanzuydam/tina4-phoenix`, `phoenix` branch, notes
- [x] Triage batch 1, the eleven oldest open issues (see `triage/LOG.md`): one still a bug (#791), one partly (#547), two not reproducible (#735, #774), one obsolete (#1057), one mostly shipped (#1036)
- [ ] Andre reviews the six drafts on the `triage/<n>` branches before anything is posted
- [ ] Triage batch 2, from #1090
- [x] Fix briefs, one per root cause: `fixes/gpre-quoted-keywords.md`, `fixes/parameter-types-in-expressions.md`
- [x] Build `master` from source on this Mac (`build/macos.sh`), unit tests green
- [ ] Andre reads the briefs
- [x] gpre quoted keywords: tests written and red on the source build (14 of 18 fail, controls green), engine-source baseline saved
- [x] gpre quoted keywords: the fix (`6c2136c3f3`) on `fix/gpre-quoted-keywords`, green on a clean build, pushed
- [x] gpre quoted keywords: fork CI green on every platform ([run](https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/47127542344))
- [ ] gpre quoted keywords: the #791 comment, then the PR (Andre reads both)
- [x] Parameter types: tests red, fix green on `fix/parameter-types-in-expressions`
- [ ] Parameter types: fork CI, firebird-qa, then the pull request (Andre reads it)
- [x] #567, #1497 and #1560 fixed and green locally; firebird-qa and CI per `PRS.md`
- [ ] firebird-devel mail for `fixes/stale-dependents.md` (#1739, #1496) - Andre reads it first
- [ ] Close-out comments for #1625, #1916, #2243 - Andre reads them first
- [ ] Candidate brief: macOS build on a newer Xcode
- [ ] Finish the writer-scaling benchmark (gaps 1 and 2)
- [ ] Experiments: read-only tablespace, per-schema default tablespace, trimmed ICU

## 2026-12-09 - found during the issue 547 release gate

- **Measured:** master `fbf44296b7` names an output column as a parameter: `select coalesce(?, ?) from t` says `Cannot determine the data type of parameter "COALESCE"` (also "CASE", "MAX"). Read in source: the message and the `par_name` fallback in `gen.cpp` came with named parameters, `36fcb9c344`. A regression candidate - needs the parent build before any issue.
- **Measured:** a master debug build (Linux arm64, `--enable-developer`) asserts on `select id from t where id + ? = true` and `... = bo` (boolean column): `couldBeDate(desc1) || couldBeDate(desc2)` in `ArithmeticNode::getDescDialect3`; also on `b = id + ?` and `update t set b = ? + 1` (blob). Release builds answer "data type not supported for arithmetic".
- **Found:** typing a parameter during DSQL pass 1 leaks into everything typed after it (the arithmetic's own descriptor, other parameters, a named parameter's later uses). A type guessed from context has to be applied after pass 1, to parameters still unknown, or it changes statements that work today.
- **Ours:** debug builds in `fb9280` need gcc (the default); clang fails to link `libEngine14.so` on `__atomic_is_lock_free`.

## 2026-12-09 - issue 567 release gate

- **Measured:** comparing exact numerics of different scales and building hash-join keys both rescale to the smaller scale in the wider operand's type, and overflow there. A cast-widened hash key (`CVT2_get_binary_comparable_desc`) changes three-way join plans: the optimizer's equivalence classes match keys with `sameAs()`, and a cast column no longer matches the plain one (`PLAN HASH (A, B, C)` becomes `PLAN HASH (A, HASH (B, C))`, an explicit PLAN too). Two-table sweeps can't show it.
- **Measured:** a master debug build (`cfe5b4e429`, Linux arm64) asserts `tdbb_bdbs[n] == NULL` (`tdbb.h` 237) on `select ... from i_n1818 where v in (cast(1 as decfloat(16)), ..., cast(1E20 as decfloat(16)))` with an index on a NUMERIC(18,18) column; the release build answers "Floating-point invalid operand". The fix build asserts the same - master's own. Script: `phoenix-linux/ncs-dbg-sql2/assert-one.sql`. A candidate issue, not reported.
- **Measured:** `-17014118346046923173168730371588410572.8` (MIN_Int128 at scale -1) can't be written as a literal: "conversion error from string". Not investigated.
- **Ours:** `isql -i <file>` sometimes doesn't exit after `quit;` on this Mac under heavy load (embedded, sweep of 11,000 statements); `run.sh` wraps it in `timeout` and the leftovers were killed.

## 2026-12-09 - issue 5748 release gate (CAST part split from 547)

- **Measured:** on master `991799369b` a searched CASE with a NULL branch types its parameter as `NULL` (SQL_NULL): `cast(case when 1 = 0 then null else ? end as varchar(20))` loses the value without an error (`'abc'` finds no row), and an integer target fails "conversion error from string". A simple CASE or DECODE spelled the same way has an unknown type instead. Candidate issue; the CASE's children cache the NULL type in `ValueIfNode::make`, so widening the CAST's check to `isNull()` describes the right type but fails at run time ("expected length 1, actual 3").
- **Measured:** a master debug build (Linux arm64, `991799369b`) asserts `stack.hasData()` (`Optimizer.h` 473, `deliverJoinConjuncts`) on `select id from t where exists (select 1 from rdb$database where id = 1)`. Release builds answer normally. Not bisected; candidate regression (the optimizer selectivity work, `fbf44296b7`, is the first suspect - theory).
- **Measured:** `cast(? as varchar(20) format 'YYYY')` describes its parameter as `VARCHAR(20)` on master; a timestamp value then fails with string truncation.
- **Found:** in a statement with named parameters, typing a parameter early is unsafe: a later use of the same name merges with it (`ParameterNode::setParameterType`, `hasOldDesc`). `DsqlCompilerScratch::FLAG_NAMED_PARAMS` tells, and positional and named can't mix.
- **Ours:** `phoenix-qa-runs/full-lock.sh` serialises full suites between agents; a `pkill -f <script>` also matches the lock wrapper's own command line and releases the lock (2026-12-09, lost the place in the queue once).

## 2026-12-24 - old issues, batch 2

- **Ours:** `qa/two-conn.sh` runs two isql sessions on one database in a fixed order, embedded in Classic (two processes) or through a SuperServer, on the Docker images and on a local engine (`MASTER=`); a session that doesn't answer within `WAIT` seconds is reported as WAITING. Kills its processes by pid: `pkill -f` missed the server under amd64 emulation and kept the container alive.
- **Measured:** isql with AUTODDL ON runs DDL in its own WAIT transaction, so `set transaction no wait; drop table t;` waits anyway. Use `set autoddl off` and a separate COMMIT to test lock behaviour; the DROP's real work (and the "in use" error) comes at COMMIT.
- **Measured (regression):** since `cbc687dbe7` DROP TABLE doesn't free the table's pages; see `triage/regressions/drop-page-leak/`.
- **Read in docs/tests:** on 6.0 a DROP TABLE commits while other attachments use the table; that's the metacache's design (firebird-qa `tests/functional/metacache/test_3dc55fb5.py`).
- **Ours:** engines built at `cbc687dbe7` and its parent load `@rpath/lib/libtommath.dylib`; the Python driver can't resolve it, so firebird-qa can't run against them, and `install_name_tool -add_rpath` has no room. isql works.
- **Measured:** the `firebirdsql/firebird:3` and `:5` tags are the same images as 3.0.14 and 5.0.4.

## 2026-12-25 - issue 9496 fix (DROP TABLE page leak)

- **Cause (read in source, measured):** `DPM_scan_marker()` gets the relation with `NOSCAN`, so a new attachment's `RelationPages` are empty and `DPM_delete_relation()` frees nothing. It also read the page space id for its ERASE after `DPM_delete_relation_pages()` -> `RelationPages::reset()` had set it to `INVALID_PAGE_SPACE`. The second bug was hidden by the first: fixing only the first gave a corrupt pointer page at the next open (pages freed, rows kept, freed again).
- **Markers are processed** at database open (`jrd.cpp` after the TIP cache), at sweep (and by every sweep worker) and in validation. Inside one attachment a dropped table's pages are never freed: by design.
- **Measured trap:** reading RDB$TABLESPACES from the marker scan at database open (`MET_tablespace()` or a plain FOR) made another tablespace's new table lose its pointer page in firebird-qa `functional/tablespace/test_gbak_ts_file_already_exists`. Cause unknown. The fix leaves tablespace pages alone.
- **Our process slips:** rebuilding into an engine folder while its full suite ran voided the run - always build to a new OUT folder. An incremental slot build leaves a stale `security6.fdb`; copy a matching one before `qa.sh setup`.

## 2026-12-25 (later) - issue 9496: tablespaces, and two more bugs on the way

- **Static MetaName (measured, fixed in the 9496 branch):** `Tablespace::getName()` kept `static const MetaName primaryName`. A MetaName points into the dictionary of the database it was made in (`MetaName::get`, `dbb_dic`), so the static dangled after that database closed, and `Cache::get(name)` matched the main file's object to a user tablespace's name. Symptom: "missing pointer page in DPM_data_pages" in `test_gbak_ts_file_already_exists` once our marker scan read RDB$TABLESPACES at open. Never keep a MetaName static.
- **CREATE TABLE ... TABLESPACE crash (measured, master, separate issue drafted in triage/regressions/ts-create-segv):** after the database is reopened, the first CREATE TABLE in an existing tablespace dies in `PAG_allocate_pages()`; reading any table of the tablespace first avoids it. Embedded and SuperServer.
- **Marker-scan reads use the system transaction:** it sees uncommitted erases, in this process and (through the TIP) in others. A vanished RDB$TABLESPACES row may be a DROP TABLESPACE that rolls back; the tablespace lock (EX while pending) tells, across processes.
- **Tablespace pages are released only under the sweep's transaction** (lockTablespace holds them); at database open the marker waits.
- **core_2668 is flaky on master too** (5 runs on base: 2 passed, 1 failed, 2 hung in SHUT_database waiting on an EXECUTE STATEMENT attachment): deselect it in full runs and run it alone.

## 2026-12-25 (evening) - issue 9496: a moved table's old copy

- **Why the old copy leaked (read in source, measured):** `ALTER TABLE SET TABLESPACE` (`DPM_copy_data()`) puts MRK_commit on the old page space and MRK_rollback on the new one, the same markers DROP TABLE uses. Two things stopped the release. Our v19 erased only the marker of a table that still exists. And `TipCache::traState()` (tpc_proto.h) checks a committed marker against "does the object still exist?" to catch a dead transaction too old for the TIP cache: a moved table still exists, so every move's MRK_commit was read as rolled back and erased. Master leaks the old copy for that reason too, on top of the NOSCAN bug.
- **Why a move back is a problem (measured, `move-release.sh`, `move-bounce.sh`):** a table moved back into a page space before its old copy there is released leaves the pointer and root rows of two copies in one page space. RDB$PAGES has no column that says which copy a row belongs to, and `DPM_scan_pages()` keeps whichever row it reads last. On master three bounces left pointer rows of three copies in the main file and 761 orphan pages.
- **No other system table knows (read in source, `relations.h`):** RDB$RELATIONS only has the current `RDB$TABLESPACE_NAME`, RDB$TABLESPACES knows nothing about tables. RDB$PAGES is the only map of a table's pages, so the old copy is recorded there.
- **What we built (ours, not upstream's design; in the 9496 branch, `6f524f3fa2`):**
  - Two new RDB$PAGES types. MRK_old_copy (259): an earlier copy, RDB$PAGE_SEQUENCE its index root page, RDB$PAGE_NUMBER its first pointer page; the pointer pages are chained by `ppg_next`, so the two numbers find all of it. MRK_copy_drop (260): free the old copies of this page space once the oldest active transaction passes its number.
  - The move retires a leftover copy in the target page space before writing its own rows: markers there become MRK_copy_drop, the leftover rows become one MRK_old_copy row. So a page space's pointer and root rows always belong to one copy.
  - The marker check asks whether the table lives in the marker's page space (RDB$RELATIONS), not whether it exists. With no RDB$RELATIONS row visible (an uncommitted DROP TABLE has erased it) it trusts the cached relation, as before.
  - A page space is released only when all of the table's markers there qualify, checked again under the relation lock.
- **Why a new row type is acceptable:** RDB$TABLESPACE_ID is new in ODS 14, which isn't released; RDB$PAGES is still changing in this cycle. **Measured:** master can't open a database holding the new rows - the attach fails and the engine then hangs shutting the database down (sampled: `unwindAttach` -> `JRD_shutdown_database` -> `CCH_flush`), embedded and through the server. Only Firebird 6 snapshots meet such databases.
- **Measured trap, ours:** testing that against the shared master server in the middle of a check run hung the server and voided one test (`stale-move`, rerun). Never point an experiment at a server another run is using.
- **Measured, master's own:** `gfix -v -full` reports page 1 of a tablespace as an orphan in any database with a table in a tablespace (one warning).
- **Three review rounds on the move release (2026-12-25 evening), each finding with a test that failed first:**
  - *Uncommitted rows (measured, `move-retry-race.sh`):* the presence check read RDB$RELATIONS through the system transaction, which also sees uncommitted rows. A sweep during an uncommitted second SET TABLESPACE took the first, rolled back move as committed, and the live copy was freed after the second one rolled back too: a consistency check and a dead server. It now reads in a read committed transaction of its own.
  - *Rollback is often "committed" (read in source, `tra.cpp` ~1488):* a rollback whose undo succeeds marks the transaction committed. So every rolled-back DDL's markers go through the presence check; the check must be right for them, not only for transactions too old for the TIP cache.
  - *`TRA_commit()` clears the thread's transaction (measured: a sweep worker crashed in `check_swept()`):* save and restore `tdbb->getTransaction()` around an internal transaction.
  - *Nested scans (read in source, second review):* scans inside page fetches, TIP lookups and transaction start ran marker evaluation too; with a transaction started there, `bump_transaction_id()` could re-enter and hand out a number twice in Classic, and a scan writing back a marker it read before a move retyped it would undo the move's change. Only release scans (open, sweep) decide markers now, under the relation lock taken before the first marker is read.
  - *Two moves in one transaction (measured, `move-same-tra-crash.sh`):* out and back in one transaction, then a crash, left the table with no pages. SET TABLESPACE now refuses that move back (`isc_dyn_ts_move_back`, DYN 337); in SuperServer, without a crash, the shared per-page-space `RelationPages` made it work (`move-same-tra-ss.sh`), Classic processes keep their own cached pages, so no row layout could cover every rollback.
  - *Validation frees pending copies (measured with a test build, `plant-old-copy.sh`):* an old-copy row whose pages the live table holds is never freed (cross-check against the live rows' pages); without the check the table goes corrupt.
  - *Checked and left (measured):* a release needs the open after the marking one, as v19 did (`one-open.sh`); 240 Classic connections against a NO WAIT writer gave no lock conflict (`conn-storm.sh`), so no lock-free pre-check was added.
- **Master bug found on the way (measured, issue drafted in `triage/regressions/gfix-ts-pip/`):** `gfix -v -full` on a database with a tablespace frees the tablespace's page inventory page (page 1) as an "orphan"; the next CREATE TABLE in the tablespace reuses it and the tablespace is corrupt. Theory: `walk_pip()` marks only page spaces already open, and a tablespace opens later in the relation walk. It also means the "1 warning" in our tablespace gfix runs was never harmless.
- **Later the same evening (measured, each with a test that failed first):**
  - *GTT lock key:* since only release scans decide markers, a sweep met a just-dropped global temporary table; its relation lock key asks for the attachment's instance (`getTempPages()`) and the server crashed (firebird-qa `core_2879`, `gtt-sweep-race.sh`). The lock is built with `TDBB_use_db_page_space`.
  - *Busy tables:* writers hold LCK_relation SW to transaction end, so an EX probe never got a busy table (`busy-writer.sh`). The scan takes SW on the relation lock (a move's PR/PW excludes it, writers don't) plus EX on a key only marker scans use (instance MAX_UINT64).
  - *The refusal was too broad:* firebird-qa `test_create_table_ts_alter_table_drop_ts` (autoddl off) creates a table and moves it out and back in one transaction. Only a table that existed before the transaction is refused now; the CREATE marker (this transaction's MRK_rollback) tells (`move-created-tra.sh`).
  - *Two engines in Classic at once collide:* runs of two engine builds in Classic mode at the same time gave "Timeout when waiting callback from other process" (they share /tmp/firebird); alone, the same tests pass. Theory, not traced.
- **Two more master issues drafted:** a rolled-back CREATE TABLE isn't released while a SuperServer stays open (`triage/regressions/create-rollback-leak/`, a 6.0 regression after `cbc687dbe7`, bisect pending); a debug assert in `DPM_delete_relation()` tests a DSQL flag against engine flags and aborts on a failed CTAS into a GTT ON COMMIT PRESERVE ROWS (`triage/regressions/ltt-assert/`).
