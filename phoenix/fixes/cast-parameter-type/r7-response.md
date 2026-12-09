# Answer to review r7 - PR.md and the phoenix branch (no code change; tip stays `fafeca95ab`)

| Finding | What was done |
|---|---|
| should-fix: NULL-branch bullet holds only for a searched CASE | The bullet now says "a searched CASE or IIF", and that a simple CASE or DECODE spelled the same way fails today and now gets the CAST's type, so the two spellings differ. r7's `cs.sql` and `nest.sql` are in `sweep-all.sh`. |
| should-fix: sweep-scripts link is a 404 | The fix folder is committed and pushed on `phoenix`. |
| nit: "any node ... as a comparison does" | Now "a node whose own type is still unknown", with SUBSTRING named as where it stops, unlike a comparison. |
| nit: count not checkable | The row points at `sweep-all.sh` and its saved output. Placeholders are filled when CI and the full suite finish. |
| nit: style | Left: `if (paramNode)` and the `ParameterNode*` declaration are master's own lines, untouched; `source &&` kept (r6 answer). |
