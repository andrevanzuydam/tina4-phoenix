# decNumber's Visual Studio project writes libtommath.bsc (#7595)

**Upstream check (2026-12-06).** No upstream PR mentions #7595; no comments. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** `extern/decNumber/msvc/decNumber_MSVC15.vcxproj` names its browse information output `libtommath.bsc` in six configurations, left from the libtommath project it was copied from.

**Fix.** The six outputs are `decNumber.bsc`. Nothing else in the project changes.

**Proof.** [test.py](decnumber-vcxproj-bsc/test.py) reads the project from a tree or git ref: [red 1/3](decnumber-vcxproj-bsc/red-2026-12-06.md) on upstream `36fcb9c344`, [green 3/3](decnumber-vcxproj-bsc/green-2026-12-06.md). The Windows build is proven by the fork's CI only - not built locally.

**Branch.** `fix/decnumber-vcxproj-bsc` (`1967cacd95`), PR text in [PR.md](decnumber-vcxproj-bsc/PR.md), not posted.
