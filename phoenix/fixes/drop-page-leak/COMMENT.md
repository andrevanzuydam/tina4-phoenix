# Comment on #9496 - posted 2026-12-26: https://github.com/FirebirdSQL/firebird/issues/9496#issuecomment-8089533418

Opens with Andre's own paragraph (OPENING.md, verbatim), then the link to the PR.

---

Sorry I didn't send a PR, I've been working through all the issues for oldest to last, checking for regressions and trying to see if I can write tests for everything so it will be easier to fix, please let me know if this is worth doing, I'd like to see the issues brought down to under a 100.

The fix is in #9510. At the next database open, `DPM_scan_marker()` doesn't know the dropped table's pages yet, so it erases the RDB$PAGES rows and frees nothing. And `DPM_delete_relation()` reads the page space id for that erase after the pages have reset it. With both fixed, the three batches stay at 1843 pages and gfix is clean.

`ALTER TABLE ... SET TABLESPACE` leaks the same way, so the PR covers it too: the move's commit marker is taken as rolled back because the table still exists, and the old copy is never freed. Freeing it needs two new RDB$PAGES row types for a table moved back before its old copy is released, and the PR explains why. The qa tests are in FirebirdSQL/firebird-qa#75.

Prepared with help from Claude (AI); I reviewed it.
