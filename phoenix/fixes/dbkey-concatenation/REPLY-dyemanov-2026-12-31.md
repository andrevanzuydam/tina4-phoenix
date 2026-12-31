# Reply to dyemanov on #9456 - posted 2026-12-31: https://github.com/FirebirdSQL/firebird/pull/9456#issuecomment-8262198526

Comment: https://github.com/FirebirdSQL/firebird/pull/9456#issuecomment-8211830339 (2026-12-30).
On approval: push `7b140f3f92` (fork branch `fix/gh-4852-review`) onto `fix/gh-4852` as a new commit, no force-push, then post this.

---

Thanks. You're right, it's dead now. With the concatenation search gone, `findDbKey()` only returns a dbkey while `position` is still 0, so `n` was 0 everywhere it was used.

Removed in `7b140f3f92`: the `position` argument, `n` in `matchDbKey()`, and the `id` of the dbkey `InversionNode`. Its only reader, `EVL_bitmap()`, picked `numbers[id]` out of a value it has already checked is exactly one dbkey long, so it now decodes that one. The `fb_assert(n == 0)` before the range case goes with it.

The 19 cases and 6 plans from the PR give the same results as before, and the firebird-qa tests that use DB_KEY give the same results as the PR's head.

Prepared with help from Claude (AI); I reviewed it.

---

## Evidence (not for posting)

- New build `r9456-v2` = `c51a9d4cca` + `7b140f3f92`, macOS arm64: `test.py` 25 passed, 0 failed, output identical to `green-2026-12-15.txt` (`green-2026-12-31-position.txt`).
- qa, every test that mentions DB_KEY (51 files): the PR head `c51a9d4cca` and the new build both fail the same 2 (none only with the change). Against master `1e3faa8d16` the new build fails one more, `tabloid/test_oltp_emul_30_compiler_check` ("invalid request BLR ... context not defined"); the PR head fails it the same way, so it comes with the branch's base `b84db08316` (build 2575), not with this commit. gh_4852 passes.
- Fork CI: run 52981554872 on `fix/gh-4852-review`.
- Left alone: `matchDbKey()`'s own check that the dbkey is this stream's is now redundant too, since `findDbKey()` checks it. Not asked for; can go if he wants.
