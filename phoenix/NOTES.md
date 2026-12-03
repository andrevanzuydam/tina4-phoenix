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

## Plan

- [x] Fork as `andrevanzuydam/tina4-phoenix`, `phoenix` branch, notes
- [x] Triage batch 1, the eleven oldest open issues (see `triage/LOG.md`): one still a bug (#791), one partly (#547), two not reproducible (#735, #774), one obsolete (#1057), one mostly shipped (#1036)
- [ ] Andre reviews the six drafts on the `triage/<n>` branches before anything is posted
- [ ] Triage batch 2, from #1090
- [ ] `fix/791`: gpre reads double-quoted C strings as identifiers in dialect 3
- [ ] Finish the writer-scaling benchmark (gaps 1 and 2)
- [ ] Experiments: read-only tablespace, per-schema default tablespace, trimmed ICU
