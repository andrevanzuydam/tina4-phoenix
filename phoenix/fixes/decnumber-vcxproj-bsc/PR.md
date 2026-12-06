# Pull request draft - not posted

**Title:** Fix #7595 - A tiny copy&paste error in decNumber_MSVC15.vcxproj
**From:** `andrevanzuydam/tina4-phoenix:fix/decnumber-vcxproj-bsc` (`1967cacd95`) **into** `FirebirdSQL/firebird:master`

---

Fixes #7595.

The decNumber project's six `<OutputFile>` entries for browse information still said `libtommath.bsc`; they're `decNumber.bsc` now.

## Testing

The fork's Windows CI builds the project: CI_RESULT.

Prepared with help from Claude (AI); I reviewed the change.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
