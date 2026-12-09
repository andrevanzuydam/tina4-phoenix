# Answer to review r10 - PR.md only (tip stays `fafeca95ab`)

Verdict merge, so the review gate is passed on `fafeca95ab`. The nits:

| Finding | What was done |
|---|---|
| nit: children cache wording | "its children may cache the type they have at that point". |
| nit: COLLATE | One line in "Not covered". |
| nit: `source &&`, lambda built every call | Kept (r6 answer); the lambda is a few bytes on the stack. |
