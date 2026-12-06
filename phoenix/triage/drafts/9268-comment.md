# Comment draft for #9268 - not posted

---

It isn't DISTINCT, it's any statement that does its work while the cursor opens, and only over the network. On a 6.0 master build (`36fcb9c344`), embedded, DISTINCT and ORDER BY both stop 0.0 s after `cancelOperation(fb_cancel_raise)`. Over TCP they ignore it and finish 16-20 s later with a normal result.

Measured with a 26-million-row cross join of `rdb$types`, cancel sent 2 s in:

| query | embedded | remote |
|---|---|---|
| `select count(*) from (select ... )` | cancelled, 0.0 s | cancelled, 0.0 s |
| `select count(*) from (select distinct ... )` | cancelled, 0.0 s | completed, 15.9-19.0 s after the cancel |
| `select first 1 ... order by 1 desc` | cancelled, 0.0 s | completed, 20.3 s after the cancel |

`cancelOperation` itself returns at once in every case.

Read in source: the sort is filled in `SortedStream::init`, so the server is still inside `op_execute` when the cancel arrives, and the client has already queued `op_fetch` behind it. `rem_port::asyncReceive` takes `op_cancel` out of turn only when no other data is waiting - its comment says so ("fallback to synchronous processing of async command (i.e. with some delay)"). So the cancel is read after `op_execute` and `op_fetch` are done. The plain `count(*)` does its work in `op_fetch` with nothing queued behind it, which is why it cancels.

The test program is a 60-line C++ file using the OO API; happy to attach it.

Prepared with help from Claude (AI); I reviewed it and ran the tests.
