# Pull request draft - not posted

**Title:** Fix #2827 - isql -ex semicolon and one-line comment problem
**From:** `andrevanzuydam/tina4-phoenix:fix/isql-extract-line-comment` (`ca0db3a816`) **into** `FirebirdSQL/firebird:master`

---

Fixes #2827.

When the source of a view, procedure, function, trigger, package or CHECK constraint ends in a `--` comment, `isql -x` writes the terminator on the comment's line:

```sql
CREATE VIEW PUBLIC.V (N) AS
select 1 n from rdb$database -- trailing comment;
```

The comment swallows the terminator, the next statement runs into this one, and the script doesn't replay. A view like that also takes every statement after it down with it.

`SHOW_print_metadata_text_blob` already handles this for column and parameter defaults: with `avoid_end_in_single_line_comment` it adds a line break when `ISQL_statement_ends_in_comment` says the text ends in one. This change passes that flag at the eight places in `extract.epp` that print a source straight before a terminator: the view, the procedure, the function, both trigger forms, the CHECK constraint, and the package header and body. Sources inside quotes, for external engines, are left as they are. Output for a source that doesn't end in a comment is unchanged.

## Testing

14 objects, each in its own database, extracted with the build's own `isql -x` and replayed into a fresh database ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/isql-extract-line-comment)). They cover each object kind with a trailing comment, plus controls: `'--'` inside a string, a block comment, no comment, a domain CHECK, and a view on a commented view. On master 9 fail to replay; with the change all 14 do.

firebird-qa full suite: the same failures as master, nothing new (two timing tests, `core_4880` and `gh_8219`, passed this time and fail on master). The fork's CI: 23 of 23 green.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
