I've tested this on master (6.0.0.2548) and it's fixed. The script from the report - an AFTER UPDATE trigger that copies `old.hvalue`, and two updates of the blob in one `EXECUTE BLOCK` - runs without "BLOB not found". The trigger copies both old values.

Build: master `9ee1900666` (6.0.0.2548), embedded, macOS arm64. Script and output: [phoenix/triage/issues/2276](https://github.com/andrevanzuydam/tina4-phoenix/tree/triage/2276/phoenix/triage/issues/2276).

```
H1_2276                         BLOB_0
H1_2276                         BLOB_1
```

I think this one can be closed.

Checked with help from Claude (AI); I ran and reviewed the script and results.
