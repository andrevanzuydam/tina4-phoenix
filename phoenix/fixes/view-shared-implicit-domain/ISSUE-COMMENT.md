# Issue comments - posted 2026-12-07, each naming #9418 in place of the fetch commands

## #5140

This is fixed on my fork, [fix/view-shared-implicit-domain](https://github.com/andrevanzuydam/tina4-phoenix/tree/fix/view-shared-implicit-domain) (`26c58918bc`): ALTER VIEW and CREATE OR ALTER VIEW now keep the old implicit domain while a view on the view still uses it, and remove it once nothing does. The same change fixes #3440 and #6384, which hit this domain from ALTER VIEW in one transaction and from ALTER COLUMN TYPE. Tested on macOS against master `427c899009`, with a firebird-qa test for each issue. I'll send the pull request when the maintainers are ready for it. If you need it before then:

```bash
git fetch https://github.com/andrevanzuydam/tina4-phoenix.git fix/view-shared-implicit-domain
git merge FETCH_HEAD
```

Prepared with help from Claude (AI); I reviewed it.

Posted 2026-12-07: [comment](https://github.com/FirebirdSQL/firebird/issues/5140#issuecomment-7497046837)

## #3440

A follow-up to my correction: this is now fixed on my fork, [fix/view-shared-implicit-domain](https://github.com/andrevanzuydam/tina4-phoenix/tree/fix/view-shared-implicit-domain) (`26c58918bc`). The full script from the report commits, and both views end up with their original definitions and dependencies. It's the same bug as #5140 and #6384: a view on a view shares the first view's implicit domain, and ALTER VIEW erased it. Tested on macOS against master `427c899009`, with a firebird-qa test. I'll send the pull request when the maintainers are ready for it. If you need it before then:

```bash
git fetch https://github.com/andrevanzuydam/tina4-phoenix.git fix/view-shared-implicit-domain
git merge FETCH_HEAD
```

Prepared with help from Claude (AI); I reviewed it.

Posted 2026-12-07: [comment](https://github.com/FirebirdSQL/firebird/issues/3440#issuecomment-7497047495)

## #6384

This is fixed on my fork, [fix/view-shared-implicit-domain](https://github.com/andrevanzuydam/tina4-phoenix/tree/fix/view-shared-implicit-domain) (`26c58918bc`): ALTER COLUMN TYPE now moves every view on the column to the new domain, views on views included, before the old implicit domain is removed, and procedures and functions reading the column keep working in the same connection. Your script commits and reads through the second view. It's the same family as #5140 (as the comment here says) and #3440. Tested on macOS against master `427c899009`, with a firebird-qa test. I'll send the pull request when the maintainers are ready for it. If you need it before then:

```bash
git fetch https://github.com/andrevanzuydam/tina4-phoenix.git fix/view-shared-implicit-domain
git merge FETCH_HEAD
```

Prepared with help from Claude (AI); I reviewed it.

Posted 2026-12-07: [comment](https://github.com/FirebirdSQL/firebird/issues/6384#issuecomment-7497048095)
