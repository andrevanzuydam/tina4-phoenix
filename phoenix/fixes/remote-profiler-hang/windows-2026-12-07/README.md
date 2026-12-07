# Windows - 2026-12-07 - OK on both builds, in both modes

Measured on Windows 11 x64 with the steps in [WINDOWS.md](../WINDOWS.md): one server at a time on port 3050, every Firebird service stopped, `remote_profile.py` with 30 sessions. Each run took under 3 seconds.

| | SuperServer | Classic |
|---|---|---|
| master | OK, 30 recorded | OK, 30 recorded |
| fix | OK, 30 recorded | OK, 30 recorded |

- **master:** `Firebird-6.0.0.2550-0-7c2e0f5-windows-x64.zip` from FirebirdSQL/snapshots `snapshot-master`.
- **fix:** `Firebird-6.0.0.2535-0-Initial-windows-x64.zip`, inside the `firebird-windows-vs-2026-x64-zip` artifact of fork CI run 47851996464 on `fix/remote-profiler-hang-review` (`d83bcd4f1a`).

Windows never had the hang, so this run checks the fix doesn't break it, and it doesn't.

**The mode is measured, not assumed.** A Classic run that quietly fell back to SuperServer would also say `OK`. After each run, [server_mode.py](server_mode.py) opens two attachments and reads `MON$SERVER_PID` for each one. In SuperServer both read the server's own process id; in Classic they differ, one process per attachment. That's the second line of each output file.

Raw output: [master-super.txt](master-super.txt), [master-classic.txt](master-classic.txt), [fix-super.txt](fix-super.txt), [fix-classic.txt](fix-classic.txt). `firebird-driver` 2.1.2 on Python 3.14. In `cmd` on this machine step 2 needs `.\isql`, because `NoDefaultCurrentDirectoryInExePath` is set.
