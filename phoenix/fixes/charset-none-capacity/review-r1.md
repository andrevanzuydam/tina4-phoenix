# Review r1 - charset-none-capacity (fix/charset-none-capacity, #5036 / CORE-4730)

Net diff: `src/dsql/DdlNodes.epp`, `AlterDomainNode::checkUpdate`, +15/-1. When the new type is text in
NONE or OCTETS, the charset differs from the old one, and `newFld.dyn_charbytelen < origFld.dyn_charbytelen`,
it raises `isc_dyn_char_fld_too_small` with the old byte length.

## What I checked

- The issue: UTF8 `varchar(8)` (32 bytes) changed to a NONE `varchar(15)` domain; 3.0+ accepts it and the
  third row then fails with "expected length 15, actual 32". 2.5.4 refused with "must be at least 32
  characters". The fix brings back the 2.5 refusal for NONE/OCTETS only.
- 2.5 (`upstream/B2_5_Release:src/jrd/dyn_mod.epp:3747-3755`) compared `DSC_string_length` (bytes) for every
  charset pair; 3.0+ compares `dyn_charlen` (characters). Bytes only matter when the target keeps the old
  bytes one per character, which is NONE and OCTETS, so narrowing it to those two is right and keeps the
  3.0 relaxation for real charset-to-charset changes (UTF8 -> WIN1252 etc. transliterate per character).
- All five callers of `checkUpdate` and how each fills `dyn_charbytelen`:
  - `AlterDomainNode::execute` (DdlNodes.epp:5884-5928): orig = `RDB$FIELD_LENGTH`, new = `type->length`
    minus `sizeof(USHORT)` for varying. Raw bytes on both sides. Correct.
  - `AlterRelationNode::modifyField` (11094, 11369 via `getDomainType` 5490): both `RDB$FIELD_LENGTH`.
    Correct, covers ALTER COLUMN TYPE with a domain and with an inline type.
  - `PackageNodes.epp:733/823` (ALTER CONSTANT): both `RDB$FIELD_LENGTH`. Correct, see nit 3.
  - LTT ALTER COLUMN TYPE (DdlNodes.epp:11736/11749): see should-fix 1.
- Before this change `dyn_charbytelen` was set by every caller but read nowhere. The fix is its first reader,
  so any caller that fills it inconsistently becomes live.
- Lifetimes/threads: none. Pure check on two stack structs inside the DDL transaction.
- Error path: `origLen` is reused for the message argument (DdlNodes.epp:5410), so the message says "at least
  32 characters", same as 2.5 and the issue's expectation. For NONE/OCTETS a character is a byte, so the
  text is accurate.
- Upstream: no PR for 5036, 4730 or `checkUpdate` (`gh pr list --state all`). `upstream/master` is 5 commits
  past the merge base and none touches `checkUpdate`. Issue still open, no developer comment besides
  aafemt's 2015 view that charset changes should be refused outright (see nit 4).
- firebird-qa: nothing pins the old behaviour. No test alters a column/domain to NONE/OCTETS/BINARY. The
  "must be at least" tests (`bugs/core_0223_test.py`, `bugs/core_3894_test.py`,
  `functional/ltt/test_ltt_object_in_use.py`) change length within one charset or to WIN125x, which the
  new branch skips (`newCharSet` not NONE/OCTETS). No `gh_5036` / `core_4730` test exists.

## Findings

### should-fix 1 - LTT path fills `dyn_charbytelen` with the varchar length word included

`src/dsql/DdlNodes.epp:11736` and `:11749`:

```cpp
origDom.dyn_charbytelen = lttField.desc.dsc_length;   // varying: n + 2
...
newDom.dyn_charbytelen = field->length;               // varying: n + 2 (DDL_resolve_intl_type, ddl.cpp:444)
```

`lttField.desc.dsc_length` is set from `field->length` (11584, 10392), and `field->length` includes
`sizeof(USHORT)` for VARCHAR. The persistent paths use the raw byte length (`RDB$FIELD_LENGTH`), and
`AlterDomainNode::execute` subtracts the length word on purpose (5900-5904). With the new comparison the LTT
path is off by two whenever CHAR and VARCHAR are mixed:

- `char(8) character set utf8` -> `varchar(31) character set none`: orig 32, new 33, accepted; VARCHAR(31)
  holds 31 bytes, the persistent path refuses the same change.
- `varchar(8) character set utf8` -> `char(32) character set none`: orig 34, new 32, refused with "must be
  at least 34 characters", though CHAR(32) holds the 32 bytes and the persistent path accepts it.

Whether an LTT keeps rows across ALTER (checkLttNotInUse only refuses other transactions) I did not verify;
the wrong message in the second case is visible either way. Change: in the LTT block, strip the length word
the way `AlterDomainNode::execute` does, e.g.

```cpp
origDom.dyn_charbytelen = DTYPE_IS_TEXT(lttField.desc.dsc_dtype) ?
	DSC_string_length(&lttField.desc) : lttField.desc.dsc_length;
...
newDom.dyn_charbytelen = field->length - (field->dtype == dtype_varying ? sizeof(USHORT) : 0);
```

(`DSC_string_length` on a varying dsc subtracts the two bytes; `lttField.desc` is the real descriptor, not the
double-adjusted `origDom.dyn_dsc`.) Add an LTT case to test.py, e.g. `create local temporary table` with
`char(8) character set utf8`, alter to `varchar(31) character set none` -> refused.

### should-fix 2 - no firebird-qa test

Upstream will want `tests/bugs/gh_5036_test.py`. The issue script is already a near-complete QA test: the
domain case with the expected "-New size specified for column S01 must be at least 32 characters." and the
table unchanged after (`show table` / select still returns 3 rows). Add a direct `type varchar(15) character
set octets` statement to it so the OCTETS branch is pinned too. Mention in the PR that a QA test is drafted.

### nit 1 - comment tag

`src/dsql/DdlNodes.epp:5068-5069`: new comments in this file cite issues as `#NNNN` (e.g. "CORE-2426 and Issue
#7924" at 11344). Prefer `// ... - #5036 (CORE-4730).` or drop the tag; the commit message carries it.

### nit 2 - `origLen` made mutable to carry the message argument

`src/dsql/DdlNodes.epp:5018` drops `const` so the else branch can overwrite `origLen`. It works, but a core
developer would more likely keep the variable const and say what is needed, e.g. a `USHORT minLen = origLen;`
set in both branches and passed at 5410, or raise right there. Cosmetic; the current form is one line
shorter.

### nit 3 - ALTER CONSTANT also gets the byte rule

`PackageNodes.epp:823` calls the same check for package constants, which have no stored rows; the value is
re-generated from the expression. So `alter constant ... type varchar(15) character set none` from a UTF8
`varchar(8)` is now refused for no data reason. The character-length rule already does the same for shorter
lengths, so this is consistent, not a bug. Worth a sentence in the PR so nobody reads it as an accident.

### nit 4 - siblings left alone (suspicions, not proven)

- UTF8 -> UNICODE_FSS with the same character length: FSS is 3 bytes per character, UTF8 up to 4. Old rows
  with supplementary characters are converted on read and may not fit (truncation or transliteration
  error). Same class as #5036 but goes through transliteration, so the byte rule would be wrong for it; not
  for this PR, maybe mention.
- aafemt's comment (any charset change can give transliteration errors on read, e.g. NONE -> UTF8 with
  invalid bytes) is a design question for firebird-devel, not this fix. The PR text already says the rule is
  conservative like the character rule; fine.

## Test

`phoenix/fixes/charset-none-capacity/test.py`: isql, embedded, UTF8 database, matching the reporter's tool and
charset. 13 cases: the issue's domain, direct NONE 15/31, OCTETS 15, CHAR, ALTER DOMAIN (refused, data still
readable), plus NONE/OCTETS with room, UTF8 widening, NONE->NONE, WIN1252->NONE (allowed) and shorter
NONE/UTF8 (still refused). Red 7/13 on master, green 13/13 on the branch (red/green logs present). It tests
the fix. Gaps: LTT (should-fix 1), NONE <-> OCTETS same length (should be allowed), CHAR <-> VARCHAR mixes.

VERDICT: merge after fixes
