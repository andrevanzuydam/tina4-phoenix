# Testing on the fork

**Read first:** the testing method in the firebird-phoenix skill, `references/testing-method.md` (andrevanzuydam/claude-skills). Short version: test the way firebird-qa does - **isql by default**; `set sqlda_display on` + `set planonly on` to see how parameters are described; PSQL `execute statement`/`execute block` for parameters as the engine handles them; the Python driver only for what isql can't do, never for parameter bugs (it types parameters from the value and hid #1361).

| Tool | What it's for |
|---|---|
| `qa.sh setup/start/stop/run/sweep` | firebird-qa against a local engine tree, configured as firebird-qa's README asks; `stop` and `sweep` leave nothing running |
| `old-red.sh <script.sql> [tags] [master]` | an isql script on released versions (official Docker images) and on master - the red before a fixing commit |
| `old25.sh` | an isql script on Firebird 2.5.9 (jacobalberty/firebird:2.5.9-ss): 2.5 has no embedded access on Linux, so it starts the image's server and runs over localhost |
| `roundtrip.sh` | extract metadata with `isql -x` and replay it into a fresh database - for `isql -x` bugs |
| `old-server.sh start/stop <tag>` | a released version as a server, for clients on this Mac |
| `fbparam/` | a C API client that sends parameters as the server describes them (`FBPARAM_LENGTH=described` = a strict client) |
| `templates/gh_NNNN_test.py` | the shape of a firebird-qa test |
