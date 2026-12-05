I've tested this on master (6.0.0.2548) and the behaviour is consistent now: `%?`, `%*`, `%+` and `%{1,2}` are all refused with "Invalid SIMILAR TO pattern". That's the "disallow them all" option the report asked for as one of the two.

Build: master `9ee1900666` (6.0.0.2548), embedded, macOS arm64. Script and output: [phoenix/triage/issues/3879](https://github.com/andrevanzuydam/tina4-phoenix/tree/triage/3879/phoenix/triage/issues/3879).

```
'abc' similar to 'a%?'      -> Invalid SIMILAR TO pattern
'abc' similar to 'a%*'      -> Invalid SIMILAR TO pattern
'abc' similar to 'a%+'      -> Invalid SIMILAR TO pattern
'abc' similar to 'a%{1,2}'  -> Invalid SIMILAR TO pattern
```

I think this one can be closed.

Checked with help from Claude (AI); I ran and reviewed the script and results.
