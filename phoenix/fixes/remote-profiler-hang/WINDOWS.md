# Testing #9407 on Windows

The Windows CI job already runs every unit test, the new IPC ones included, on x64, x86 and arm64. This run adds what unit tests can't: a real server, one attachment profiling another, in SuperServer and in Classic. The change touches code Windows shares (the sender checks the receiver is alive after taking the lock; a file taken over is cleared), so we're checking it doesn't break Windows, where the hang itself was already fixed.

## 1. Two builds

- **The fix:** `firebird-windows-vs-2026-x64-zip` from the fork's CI run on `fix/remote-profiler-hang-review` (`d83bcd4f1a`; later commits only touch comments and tests): https://github.com/andrevanzuydam/tina4-phoenix/actions/runs/47851996464/artifacts/16073959066 (sign in to GitHub to download). The script: [remote_profile.py](remote_profile.py).
- **Master:** `Firebird-6.0.0.2550-0-7c2e0f5-windows-x64.zip` (or newer) from https://github.com/FirebirdSQL/snapshots/releases/tag/snapshot-master.

Unzip into `C:\fb-master` and `C:\fb-fix`, and make `C:\fbtest`.

## 2. Once per build: a SYSDBA password

In each folder, with no server running:

```
isql -q -user sysdba security.db
create user sysdba password 'masterkey';
commit;
quit;
```

If `cmd` says `isql` isn't recognised, use `.\isql`: some machines set `NoDefaultCurrentDirectoryInExePath`, which stops Windows running programs from the current folder.

## 3. Python

```
pip install firebird-driver
```

and copy `remote_profile.py` from this folder somewhere handy.

## 4. The runs - one server at a time, all on port 3050

For each build (`C:\fb-master`, then `C:\fb-fix`):

1. **SuperServer:** in the build folder run `firebird.exe -a` (it sits in the tray). In another prompt:
   ```
   set FB_CLIENT=C:\fb-fix\fbclient.dll
   python remote_profile.py localhost/3050:C:\fbtest\prof.fdb 30
   ```
   (`C:\fb-master\fbclient.dll` for master.) Then stop the server from its tray icon.
2. **Classic:** add `ServerMode = Classic` to the end of that folder's `firebird.conf`, start `firebird.exe -a` again and run the same command. Stop the server, and take the line out again.

## 5. What to send back

The last line of each of the four runs:

- `OK: 30 remote sessions in N s, 30 recorded` - good.
- `HANG: no progress for 30 s at ...` - the script stopped itself; say which build and mode.
- Anything else (a Python traceback) - paste it.

On macOS the fix gives `OK` in every mode, and master in Classic gives `HANG ... session 1: finish_session`. On Windows both builds should give `OK`; the point is that the fix doesn't change that.
