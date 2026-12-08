# Issue - for comment, posted 2026-12-08 as [9419](https://github.com/FirebirdSQL/firebird/issues/9419)

**Title:** For comment: a smaller Linux install - shared C++ runtime and a pinned ICU

---

The Linux install has grown from about 20 MB in 3.0 to about 45-50 MB in 4.0 and 5.0, and most of the growth is the C++ runtime linked statically into every binary. Separately, Linux builds use the operating system's ICU, so an OS upgrade can leave UNICODE collations unusable until `gfix -icu` runs. I'd like to ask whether two changes would be welcome before anybody spends time on them: an install option that links the C++ runtime shared, and shipping a pinned ICU on Linux the way the Windows kit already does, with its data trimmed to what the engine uses.

## What we measured

Size of the Firebird folder in the official Docker images, ICU not included:

| Version | Install | Engine plugin | `fbguard` |
|---|---|---|---|
| 2.5.9 | 19.0 MB | 5.5 MB (`fbserver`) | 0.13 MB |
| 3.0.14 | 20.6 MB | 7.5 MB | 0.10 MB |
| 4.0.7 | 49.9 MB | 10.1 MB | 1.25 MB |
| 5.0.4 (arm64) | 43.7 MB | 10.2 MB | 0.98 MB |

- **The step in 4.0 is the C++ runtime.** `builds/posix/make.rules` adds `-static-libstdc++` on every platform except macOS. In a 6.0 master build (aarch64), 0.82 MB of `fbguard`'s 1.13 MB of symbols is the runtime, and `isql`, `libfbclient` and the engine carry 0.8-0.9 MB each. With 31 binaries in the install, that's in the region of 25 MB (estimate from symbol sizes).
- **The engine itself grew modestly**: 5.5 MB to about 10.5 MB across four major versions, with DECFLOAT, INT128, RE2, time zones, replication and parallel workers on board. RE2 is about 0.22 MB of it and decNumber about 0.09 MB.
- **ICU's data is bigger than Firebird.** `icudt77l.dat` is 31.9 MB. The engine binds 50 ICU functions: collation, case mapping, a transliterator for `_CI_AI`, the converters for the ICU character sets, and time zones. By its table of contents, about 19 MB of the data is break iterators, unit, currency, language and region names, time zone display names and number spell-out, none of which those 50 functions read (from reading `unicode_util.cpp`, not yet proven by trimming it).

## Why ICU on Linux matters more than size

Collation keys depend on the ICU version, so a database moved to a host with another ICU fails with "An ICU library with collation version ... is required but was not found". It has come up again and again: #7463, #7950 (on the QA host itself), #8715 (Debian 12 to 13, and `gfix -icu` can't run on a read-only replica), #8863 (Linux to Windows) and #7157. Windows avoids it because the kit ships ICU 77.1.

## What I'd propose, for comment

1. **Shared C++ runtime as a configure option**, keeping static as the default for the portable tarball. Distribution packages and containers already have a matching `libstdc++`.
2. **Ship a pinned ICU in the Linux kit**, as on Windows, so a database keeps its collation version across OS upgrades. The system ICU stays available through `icu_versions` in `fbintl.conf` for packagers who want it.
3. **Trim the shipped ICU data** with ICU's own data filter (the Windows readme already uses one), keeping all collation data, the time zone rules and the converters `fbintl` opens.

## Questions

- Was static `libstdc++` chosen only for the portable tarball, or is there another reason it has to stay?
- Would a pinned ICU on Linux be acceptable, given packagers usually want the system one?
- Is a trimmed ICU data file something you'd accept, if firebird-qa passes in full with it?

If any of this is welcome, we'll build it on a fork, measure the install and run the full firebird-qa suite before sending anything.

Prepared with help from Claude (AI); I reviewed it and the measurements.
