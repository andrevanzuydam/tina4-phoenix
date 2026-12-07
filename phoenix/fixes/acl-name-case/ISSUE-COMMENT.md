# Issue comments - drafts, not posted

## #8212

This is fixed on my fork, [fix/acl-name-case](https://github.com/andrevanzuydam/tina4-phoenix/tree/fix/acl-name-case) (`da108b535a`). When the table's ACL was built, the entries for P1 and "p1" were merged by a name comparison that ignored case, so one absorbed the other; the access check compares names exactly, so P1 was refused. Now both compare the same way. Users JOE and "joe" had the same problem. Tested on macOS against master `427c899009`, with a firebird-qa test ([gh_8212_test.py](https://github.com/andrevanzuydam/firebird-qa/blob/fix/gh-8212-test/tests/bugs/gh_8212_test.py)) that also fails on 5.0.4 and 3.0.14. An existing database keeps its broken ACL until a GRANT or REVOKE on the table rebuilds it. I'll send the pull request when the maintainers are ready for it. If you need it before then:

```bash
git fetch https://github.com/andrevanzuydam/tina4-phoenix.git fix/acl-name-case
git merge FETCH_HEAD
```

Prepared with help from Claude (AI); I reviewed it.
