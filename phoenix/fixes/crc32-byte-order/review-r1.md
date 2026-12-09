# Review r1 - crc32-byte-order (fix/crc32-byte-order, #7898)

Net diff: one hunk in `src/common/classes/TomCryptHash.cpp`, `Crc32HashContext::finish` (lines 163-171 on the branch). It reads `crc32_finish`'s 4 output bytes as big-endian instead of as a native `SLONG`.

On little-endian it is right: red/green show 'Firebird' going from -801621758 to 37304528 (zlib 0x023938D0), and the check value of '123456789' to 0xCBF43926. The library's own vector agrees: `crc32_test` in `extern/libtomcrypt/src/misc/crc32.c:186` expects `{b3 73 76 ef}` for "libtomcrypt", and zlib gives 0xb37376ef.

Upstream: no PR mentions 7898, CRC32 or Crc32HashContext (searched `--state all`). The issue is open with no comments. `TomCryptHash.cpp` hasn't changed upstream since the merge base.

## Findings

### 1. should-fix - the "big-endian bytes" premise is false on big-endian hosts, so the fix is still wrong there
`extern/libtomcrypt/src/misc/crc32.c:175-177`:

```c
for (i = 0; i < size; i++) {
   h[i] = ((unsigned char*)&(crc))[size-i-1];
}
```

`crc32_finish` doesn't write big-endian. It writes the CRC's **native** bytes in reverse order: big-endian bytes on LE, little-endian bytes on BE. So:

- The old code, which read those bytes back natively, gave `bswap(crc)` on **every** platform. The output was wrong, but it was the same everywhere.
- The new code assembles the bytes as big-endian, so it is right on LE and still byte-swapped on BE. Firebird still builds for BE: `configure.ac:205` has powerpc64-freebsd, and `WORDS_BIGENDIAN` is in `configure.ac:1174`.

That makes the new comment ("writes the checksum as big-endian bytes") wrong. It also makes the PR text wrong in two places: "on a big-endian platform it would return the standard value", and "the current result isn't a stable format to preserve". The current result *is* stable across platforms. That changes the compatibility argument in finding 2.

Concrete change, which works on both byte orders and leaves the library's internals alone: undo exactly what the library does.

```cpp
void Crc32HashContext::finish(dsc& result)
{
	// crc32_finish() stores the CRC's native bytes in reverse order, so reading them back
	// as a native integer gives the byte-swapped CRC; reverse them again (see #7898).
	UCHAR bytes[sizeof(ULONG)];
	crc32_finish(&statePtr->ctx, bytes, sizeof(bytes));

	ULONG crc;
	UCHAR* const p = reinterpret_cast<UCHAR*>(&crc);
	for (unsigned i = 0; i < sizeof(crc); ++i)
		p[i] = bytes[sizeof(crc) - 1 - i];

	hash = static_cast<SLONG>(crc);
	result.makeLong(0, &hash);
}
```

An alternative is to keep the patch and wrap the big-endian assembly in `#ifndef WORDS_BIGENDIAN`. The loop is simpler.

Suspicion, not verified: the default posix build uses the **system** libtomcrypt (`configure.ac:614`, `TOMCRYPT_BUILD=N`). If a distro's libtomcrypt version fixed `crc32_finish` to emit true big-endian on BE, the loop would be wrong on that BE build. LE is unaffected either way. Reading `statePtr->ctx.crc ^ 0xFFFFFFFF` directly would be immune to this, but it depends on `crc32_state`'s layout and `_CRC32_NEGL`. The loop is the safer default.

### 2. should-fix - silent result change for persisted values; the PR must say so plainly
`HASH(x USING CRC32)` is deterministic, so users can put it in expression indexes, COMPUTED BY columns, CHECK constraints and stored columns. After the upgrade, every value computed by an existing LE server comes out different. An expression index on `hash(x using crc32)` then returns no rows for equality lookups until it is rebuilt.

No ODS change catches this. Because the old value was the same on every platform (finding 1), "it was never stable" isn't a valid answer. The change is still worth making: the function is documented as CRC32 with polynomial 0x04C11DB7 (`doc/sql.extensions/README.builtin_functions.txt:607`), and a standard CRC-32 is what users expect.

Fix the PR description:
- drop the big-endian claim
- state that the old result was byte-swapped on all platforms
- name the consequence: rebuild expression indexes and recompute stored values that use `HASH(... USING CRC32)`
- target master only (no backport to 5.0/4.0 without a maintainer asking)
- suggest an `rlsnotes60` entry

Whether this break is acceptable is the maintainers' call. The PR should ask it outright, not leave it in a release-note aside.

### 3. should-fix - no firebird-qa test pins the value
`grep -rni crc32` in firebird-qa/tests finds only `bugs/gh_7767_test.py`, a timing test that doesn't check values. So nothing pins either the old or the new result, and nothing in QA breaks. That also means nothing stops a regression.

For upstream, add `tests/bugs/gh_7898_test.py` with the known vectors:
- `hash('Firebird' using crc32)` = 37304528
- `hash('123456789' using crc32)` = -873187034 (the standard check value 0xCBF43926)
- one binary literal, and one blob longer than a segment

The phoenix `test.py` is fine as a red/green harness: 4/5 fail before, 5/5 pass after. The empty-string case passes both ways, which is expected, since CRC of empty input is 0. It runs only on LE, so it can't catch finding 1.

### 4. nit - style (`TomCryptHash.cpp:165-169`)
- C-style casts `(SLONG)` and `(ULONG)`. Reviewers ask for `static_cast` (coding-style.md, #9065).
- The assembly line is about 110 columns. Prefer lines under 80.
- `sizeof bytes`: the file already uses `sizeof hash`, so that is acceptable, but `sizeof(bytes)` matches the rest of the tree.
- The issue reference reads "- #7898". The team's form is "(see #7898)".
- The block in finding 1 covers all four.

### 5. nit - PR.md still has placeholders
`QA_RESULT` and `CI_RESULT` are unfilled. The sentence "on a big-endian platform it would return the standard value" has to go (finding 1).

## Other checks
- Paths: `finish` is only reached with a live context. NULL input is handled before hashing in `SysFunction.cpp`. Empty input gives 0 on both sides. Long input goes through `update` in pieces, and the fix doesn't touch that. Nothing here throws.
- Threads: the context is per call, so there is no shared state.
- Siblings: `crc32_finish` has no other caller in `src/`. The `LibTomCryptHashContext` subclasses (MD5/SHA*) return byte strings, which are order-correct by definition. `CRC32C.cpp` is a different algorithm (Castagnoli, page checksums) and is unaffected.
- Lifetimes: no change.

VERDICT: merge after fixes
