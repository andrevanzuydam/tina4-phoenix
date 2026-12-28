# A read that fails with "Format N missing" leaves the database unable to shut down

Found 2026-12-28 while bounding the qa test for issue 9517 (lost format), master 6.0.0.2626-1e3faa8d16, SuperServer and embedded.

- **Measured:** after the 9517 sequence (format undone, COMMIT), `select id, s from test` fails with "Format 3 missing for relation". When the last attachment then detaches, `JRD_shutdown_database` -> `CCH_shutdown` -> `CCH_flush` waits in `SyncObject::wait` forever. The garbage collector thread is idle on its semaphore; no live thread holds the sync (`sample` of the server).
- **Measured:** the same script without that SELECT shuts down normally; with only the SELECT (no wider INSERT) it hangs.
- **Theory:** the error is raised while a page buffer's sync is held, and the error path doesn't release it, so the flush at shutdown waits on a lock nobody will release.
- With the 9517 fix the format is never missing, so the hang doesn't happen. The error path itself is still worth a look: any "Format N missing" (a corrupt or half-restored database) may hang the shutdown the same way. Not traced further.
