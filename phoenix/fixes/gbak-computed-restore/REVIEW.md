# #3540 - review pack (gbak restore of computed fields)

- **Branch:** `fix/gbak-computed-restore` `9f34dbd571` (2 commits on `427c899009`); firebird-qa `fix/core-3165-test` `78f9b098`.
- **Details of the work:** [WORK.md](WORK.md) - diff, red/green commands and output, firebird-qa comparison, what was checked.
- **Review round 1** ([review-r1.md](review-r1.md)): merge after fixes - 0 blockers, 1 should-fix, 3 nits. All four done: test marked `>=6.0` (fixed in 6.0 only) and NOTES list only measured versions (`78f9b098`); `store_computed_placeholder` moved next to `store_blr_gen_id` where it's declared (`9f34dbd571`, a pure move - checked); the PR text names the one-format side effect and the CORE-5097 cast. After the move: rebuilt, `core_3165`, `core_1725`, `core_3858_1` pass. Round 2: running.
- **Metrics (our CLI client's metrics command) and Carbonah, restore.epp base vs fix:** LOC 11,982 -> 12,006, complexity 2,038 -> 2,043 (the new function and three calls); offenders 86 -> 87 - one more duplicated block (the three-line call repeated in `get_global_field`'s three version branches, which already mirror each other) while duplicated lines fall 916 -> 908; the only complexity offender that changes ("STORE complexity 38") goes away. Carbonah: one E004 finding, the same on base and fix.
- **Proof:** red on master, green on the fix, through firebird-qa; 159 restore tests unchanged apart from core_3165; unit tests pass. Not run: Linux, Windows (fork CI), Classic, debug build.
- **Found on the way:** restore loses computed fields' `RDB$DEPENDENCIES` rows - [finds/restore-computed-dependencies.md](../../triage/finds/restore-computed-dependencies.md), needs check running.
- **PR text:** [PR.md](PR.md), no intro note.
