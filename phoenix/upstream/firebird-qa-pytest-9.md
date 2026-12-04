# Issue draft for FirebirdSQL/firebird-qa - not posted

**Repo:** FirebirdSQL/firebird-qa (an issue needs no fork)
**Title:** Plugin crashes on pytest 9 after the first test: `_locationline()` gets a string node id

---

With pytest 9 and `-vv`, the plugin stops the whole run after the first test with a pytest INTERNALERROR. The Docker run hits it, and so does the firebird repo's QA workflow: its [run on 2026-11-18](https://github.com/FirebirdSQL/firebird/actions/runs/44316812138) collected 3,236 tests and ran one.

pytest 9 changed `TerminalReporter._locationline()` to take a `NodeId`, and pytest calls it with `rep.id`. `pytest_runtest_logreport` in `src/firebird/qa/plugin.py` still passes `rep.nodeid`, which is a string (line 289 on master, line 268 in 0.20.2). With `-vv`, `_locationline` reads `nodeid.path`:

```
INTERNALERROR>   File ".../firebird/qa/plugin.py", line 268, in pytest_runtest_logreport
INTERNALERROR>     line = (rep._qa_id_ + ' ') if self.install_terminals else self._locationline(rep.nodeid, *rep.location)
INTERNALERROR>   File ".../_pytest/terminal.py", line 1088, in _locationline
INTERNALERROR>     if self.verbosity >= 2 and (nodeid.path != nodes.norm_sep(fspath)):
INTERNALERROR> AttributeError: 'str' object has no attribute 'path'
================ 1 passed, 128 deselected, 7 warnings in 8.72s =================
```

Versions in that run: firebird-qa 0.20.2, pytest 9.2.0, Python 3.10.12, the repo's Docker image (`docker/run.sh` runs pytest with `-vv`).

Two things meet in the Docker image. It's Ubuntu 22.04 with Python 3.10, and firebird-qa 0.22 needs firebird-driver 2.x, which needs Python 3.11, so pipx settles on firebird-qa 0.20.2. And `pytest>=7.4` has no upper bound, so the same install picks up pytest 9.2, released on 2026-10-27.

Either of these should fix it, and I'm happy to send a pull request for whichever you prefer:

- pass the node id object when there is one: `self._locationline(getattr(rep, 'id', rep.nodeid), *rep.location)`
- or pin `pytest<9` in `pyproject.toml` until the plugin supports it

As a workaround on my fork I pin `pytest<9` when the image is built, and the suite runs: [link to our pinned run once it has finished].

Checked with help from Claude (AI); I read the pytest and plugin sources and ran the workflow myself.
