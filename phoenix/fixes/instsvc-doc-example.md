# install_windows_manually.txt shows a nonexistent instsvc switch (#7994)

**Upstream check (2026-12-06).** mrotteveel moved it to the main repository; no PR. `upstream/master` is `36fcb9c344`.

**Problem.** `doc/install_windows_manually.txt` says `instsvc install -auto -superserver -guardian -name secondservice`; instsvc has no `-superserver`.

**Fix.** Read in source: instsvc's usage (`install_svc.cpp`) lists `-a[uto] | -d[emand]`, `-g[uardian]`, `-l[ogin]`, `-n[ame]`, `-i[nteractive]` and says the architecture comes from ServerMode. The example drops `-superserver` and a line says where the architecture is set. Documentation only - not run on Windows here.

**Branch.** `fix/instsvc-doc-example` (`bd674f6332`), PR text in [PR.md](instsvc-doc-example/PR.md), not posted.
