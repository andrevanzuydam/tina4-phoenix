# Testing #9280 on Windows

Nobody builds Firebird on Windows here, so the builds come from GitHub Actions. You'll test two builds, master (the bug should show) and the fix (it shouldn't), with the same script.

## 1. Get the two builds

- **The fix:** take the `firebird-windows-x64-zip` artifact from the fork's CI run on `fix/parallel-index-session-settings` (`95fb81da24`): https://github.com/andrevanzuydam/tina4-phoenix/actions. That run shows as "queued" only because its two macOS jobs wait on GitHub's macOS runners; the Windows jobs finished and their artifacts are there (run 47741383272, direct link: https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/47741383272/artifacts/16028929822).
- **Master:** take `Firebird-6.0.0.2550-0-7c2e0f5-windows-x64.zip` (or whatever is newest) from https://github.com/FirebirdSQL/snapshots/releases/tag/snapshot-master. It's newer than our base `36fcb9c344`, but #9280 is still open, so the bug is still in it.

Unzip them into two folders, say `C:\fb-master` and `C:\fb-fix`.

## 2. Turn on parallel workers

In **both** folders, add these two lines to the end of `firebird.conf`:

```
ParallelWorkers = 4
MaxParallelWorkers = 8
```

`MaxParallelWorkers` defaults to 1 and caps `ParallelWorkers`, so without it the workers never start, and both builds pass for the wrong reason.

## 3. Run the script

Copy `gh9280.sql` from this folder into each build folder and make `C:\fbtest`. Make sure no Firebird service is running, so `isql` opens the database embedded with that folder's engine and `firebird.conf`. Then, in a command prompt:

```
cd C:\fb-master
isql -q -i gh9280.sql > master.txt 2>&1
del C:\fbtest\gh9280.fdb

cd C:\fb-fix
isql -q -i gh9280.sql > fix.txt 2>&1
del C:\fbtest\gh9280.fdb
```

Each run inserts 30,000 rows and builds the indices; on Windows 11 it took about 2 seconds.

If `cmd` says `'isql' is not recognized`, Windows is set not to run programs from the current folder (`NoDefaultCurrentDirectoryInExePath`). Use `.\isql` instead.

## 4. Read the result

- **Fix:** all eight counts read `30000`.
- **Master:** the `_NATURAL` lines read `30000`, and `TZ_INDEXED`, `ROUND_INDEXED` and `PARTIAL_INDEXED` read less (11,424 with 4 workers, on macOS and on Windows).
- If either run stops at `ParallelWorkers = 1 must be set to 2 or greater`, the conf lines didn't take. If it stops at "At least 2 PP", the table didn't fill enough pages.

Send me `master.txt` and `fix.txt` and they go in the review pack.

Measured on Windows on 2026-12-07: master red, fix green. See [windows-2026-12-07/](windows-2026-12-07/).
