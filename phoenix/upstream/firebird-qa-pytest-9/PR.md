# Pull request for FirebirdSQL/firebird-qa - posted 2026-12-04 as [#46](https://github.com/FirebirdSQL/firebird-qa/pull/46)

**Title:** Fix crash with pytest 9 in the terminal reporter
**From:** `andrevanzuydam/firebird-qa:fix/pytest-9` (`bd487b6f`) **into** `FirebirdSQL/firebird-qa:master`

---

With pytest 9 and `-vv`, the plugin stops the whole run after the first test with a pytest INTERNALERROR. This fixes the plugin, and pins `pytest<9` in the Docker image, which can only install an older firebird-qa. The firebird repo's QA workflow hits the crash: its [run on 2026-11-18](https://github.com/FirebirdSQL/firebird/actions/runs/44316812138) collected 3,236 tests and ran one.

```
INTERNALERROR>   File ".../firebird/qa/plugin.py", line 268, in pytest_runtest_logreport
INTERNALERROR>     line = (rep._qa_id_ + ' ') if self.install_terminals else self._locationline(rep.nodeid, *rep.location)
INTERNALERROR>   File ".../_pytest/terminal.py", line 1088, in _locationline
INTERNALERROR>     if self.verbosity >= 2 and (nodeid.path != nodes.norm_sep(fspath)):
INTERNALERROR> AttributeError: 'str' object has no attribute 'path'
```

pytest 9 identifies a report by a `NodeId` (`report.id`), and at `-vv` its `TerminalReporter._locationline()` reads the id's `.path`. `QATerminalReporter.pytest_runtest_logreport` still passed `report.nodeid`, a string.

The change:

- `plugin.py` - use `report.id` when it exists, for `_locationline()` and for the progress counter, and fall back to `report.nodeid` on older pytest. Also set `_current_logreport`, as pytest 9's own reporter does.
- `Dockerfile` - `pipx install --preinstall 'pytest<9' ...`. `docker/run.sh` runs pytest with `-vv`, and the image is Ubuntu 22.04 with Python 3.10. firebird-qa 0.22 needs firebird-driver 2.x, which needs Python 3.11, so pipx installs firebird-qa 0.20.2, and a fixed release would never reach the image. An alternative is to move the image to Python 3.11 or later; I've kept the change small.
- `CHANGELOG.md` - under Unreleased, Fixed.

I've tested the plugin against Firebird 6.0 with 12 tests from `tests/bugs`, on pytest 9.2.0 (`-vv`, `-v`, no flag, `-vv --install-terminal`), 8.4.2 (`-vv`, `-v`, no flag) and 7.4.4 (`-vv`). All pass, and with `-v` or `-vv` the counter reaches `[12/12]`. Unfixed, pytest 9.2.0 crashes as above with `-vv`, and runs with `-v`. With the same pin, the firebird QA workflow [on my fork](https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/47306377351) ran the whole suite against a Firebird 6 build of master in 47 minutes: 2,832 passed, 222 failed, 182 skipped, 8 errors.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
