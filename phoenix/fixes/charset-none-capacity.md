# A UTF8 column can be changed to fewer bytes of NONE, and its data is lost (#5036)

**Upstream check (2026-12-06).** No upstream PR covers it and #5036 (2015) has no comments. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** `alter table test alter column s01 type dmxx` takes a `varchar(8) character set utf8` column (32 bytes) to a `varchar(15) character set none` domain (15 bytes) without a word. Afterwards a row holding 16 bytes can't be read: "string right truncation - expected length 15, actual 16". The same through a direct ALTER COLUMN TYPE, OCTETS, CHAR, and ALTER DOMAIN.

**Cause (read in source).** `AlterDomainNode::checkUpdate` compares character lengths only (15 >= 8). Converting to NONE or OCTETS keeps the old bytes, one character per byte, so 8 UTF8 characters need up to 32. Old records are converted when read, so the loss only shows on the next SELECT.

**Fix.** In the text-to-text case, when the new character set is NONE or OCTETS and differs from the old one, the new length in bytes must be at least the old length in bytes, else the usual "New size specified for column ... must be at least N characters" (N = old bytes = characters of NONE).

**Behaviour change.** A UTF8 VARCHAR(100) holding only ASCII can no longer be changed to NONE VARCHAR(100); it needs VARCHAR(400). That's the same rule the engine applies to character lengths: it refuses what might not fit, without reading the data.

**Proof.** [test.py](charset-none-capacity/test.py), a fresh database per case through isql:
- refused, data still readable: the issue's domain, direct NONE 15 and 31, OCTETS 15, CHAR(31) NONE, ALTER DOMAIN
- allowed as before: NONE 32, OCTETS 32, a wider UTF8, NONE to NONE, WIN1252(10) to NONE(10)
- refused as before: shorter NONE, shorter UTF8
- red 7/13 on upstream `36fcb9c344`, [green 13/13](charset-none-capacity/green-2026-12-06.md)
- firebird-qa: the 62 tests with ALTER ... TYPE or ALTER DOMAIN fail the same 2 as master

**Not covered.** NONE to a multi-byte set and other single-byte targets (WIN1252 from UTF8) are unchanged: characters are transliterated there, not copied as bytes.

**Branch.** `fix/charset-none-capacity` (`340cc5f647`), PR text in [PR.md](charset-none-capacity/PR.md), not posted.
