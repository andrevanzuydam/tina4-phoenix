# Windows - 2026-12-07 - master red, fix green

Measured on Windows 11 x64 with `ParallelWorkers = 4` and `MaxParallelWorkers = 8`, the database opened embedded and no Firebird service running. Both runs used `gh9280.sql` as committed and took about 2 seconds each.

- **master:** `Firebird-6.0.0.2550-0-7c2e0f5-windows-x64.zip` from FirebirdSQL/snapshots `snapshot-master`. The three indexed counts read 11,424, the same number as on macOS with 4 workers.
- **fix:** `Firebird-6.0.0.2548-0-Initial-windows-x64.zip`, the `firebird-windows-x64-zip` artifact of fork CI run 47741383272 on `fix/parallel-index-session-settings` (`95fb81da24`). All eight counts read 30,000.

The raw output is in [master-pw4.txt](master-pw4.txt) and [fix-pw4.txt](fix-pw4.txt), produced by the commands in [WINDOWS.md](../WINDOWS.md) with `.\isql` in place of `isql`.
