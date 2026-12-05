I've checked this on master (6.0.0.2548) and it's fixed. Neither "supress" nor "priviledge" is left anywhere in `src`, so the gpre switch help and the client and server messages the patch touched no longer carry them.

Source: master `9ee1900666` (6.0.0.2548). Script and output: [phoenix/triage/issues/4719](https://github.com/andrevanzuydam/tina4-phoenix/tree/triage/4719/phoenix/triage/issues/4719).

```
supress: 0 files
priviledge: 0 files
```

I think this one can be closed.

Checked with help from Claude (AI); I ran and reviewed the script and results.
