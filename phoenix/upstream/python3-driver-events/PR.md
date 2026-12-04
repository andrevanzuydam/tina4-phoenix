# Pull request for FirebirdSQL/python3-driver - posted 2026-12-04 as [#83](https://github.com/FirebirdSQL/python3-driver/pull/83)

**Title:** Fix events on macOS arm64: pass isc_event_block() names as variadic arguments
**From:** `andrevanzuydam/python3-driver:fix/macos-arm64-event-block` (`b17ddda7`) **into** `FirebirdSQL/python3-driver:master`

---

On macOS arm64 (Apple Silicon), event registration is broken: with one event name the Python process crashes with a segmentation fault, and with more names the events never arrive. `isc_event_block()` is variadic in C, and the driver passes the event names as fixed arguments, which only works where both kinds are passed the same way.

## Problem

`FirebirdAPI.isc_event_block()` appends one `STRING` per event name to `C_isc_event_block.argtypes` and calls the function with them, so ctypes passes the names as fixed arguments. Apple's arm64 calling convention passes variadic arguments on the stack, not in registers, so `isc_event_block()` reads its names from the wrong place. On x86-64 and on Linux arm64 both kinds travel the same way, which is why it works there.

What it does to the event parameter buffer, for `isc_event_block(..., b'phoenix')` against the Firebird 6 client library on macOS arm64:

```
fixed arguments    (Python 3.14)  b'\x01\x05\x80\xdc\xf8n\x01\x00\x00\x00\x00'   no name, pointer bytes
fixed arguments    (Python 3.12)  segmentation fault
variadic           (Python 3.12)  b'\x01\x07phoenix\x00\x00\x00\x00'
variadic           (Python 3.14)  b'\x01\x07phoenix\x00\x00\x00\x00'
```

`tests/test_events.py::test_one_event` crashes the test run on macOS arm64, and so does firebird-qa's `bugs/core_3095_test.py`.

## Fix

`isc_event_block()` keeps `argtypes` to its three fixed parameters and passes the names after them as `STRING(name)`, so ctypes calls it as variadic. It also no longer rewrites `argtypes` on the shared function object at every call.

The event count is declared `c_int` instead of `ISC_USHORT`. Apple's system libffi, which Homebrew's Python uses, fails `ffi_prep_cif_var()` when the last fixed argument is narrower than `int` (`RuntimeError: ffi_prep_cif_var failed`); Pythons that bundle their own libffi accept either. The count is at most 15.

- `tests/test_events.py::test_event_block_names` checks the buffer `isc_event_block()` builds, without a server event: it fails on macOS arm64 before the fix and passes after.
- `development/fbapi.md` notes how to call a variadic function, and `CHANGELOG.md` has the entry under Unreleased.

## Testing

`tests/test_events.py` against Firebird 5.0.4:

| Platform | Python | Before | After |
|---|---|---|---|
| macOS arm64 | 3.12 (uv) | segfault in `test_one_event`; `test_event_block_names` fails | 5 passed |
| macOS arm64 | 3.11 (Homebrew, system libffi) | - | 5 passed |
| macOS arm64 | 3.14 (uv) | - | 5 passed |
| Linux arm64 (Docker, `firebird-embedded` 5.0) | 3.12 | 5 passed | 5 passed |
| Linux x86-64 (Docker, `firebird-embedded` 5.0) | 3.12 | 5 passed | 5 passed |

The rest of the suite on macOS arm64, before and after, is the same: 178 passed, 2 skipped, and the same 5 failures, which come from the local setup (an embedded/server lock conflict, and a Firebird 6 client against a Firebird 5 server). `test_nbackup` and `test_nrestore` hang in that setup with or without the change and were left out.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
