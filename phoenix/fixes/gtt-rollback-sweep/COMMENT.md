# Comment on #9548 - draft 2027-01-01, not posted

---

I can reproduce this on master (`e93472a054`) and on 5.0.4, with isql through SuperServer on macOS arm64. The count after the ROLLBACK is 0, and after `gfix -sweep` it's 100000; with 1,000 rows it stays 0. The code agrees with the analysis: `VIO_sweep` skips temporary tables, and `TRA_sweep` then moves the OIT past the dead transaction, so its versions in the attachment's GTT instance read as committed.

I'd like to fix it, and see three ways, so I'd rather ask which you'd take:

1. When a transaction that wrote to a PRESERVE ROWS GTT instance loses its undo log, the rollback backs out its versions in the attachment's own instances before marking it dead.
2. The attachment remembers its dead transactions that wrote to its GTT instances, and visibility checks that list before the OIT rule.
3. The OIT doesn't pass such a dead transaction while its attachment is alive.

1 looks the smallest to me. Script and output: [gtt-rollback-sweep](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/triage/finds/gtt-rollback-sweep).

Prepared with help from Claude (AI); I reviewed it.
