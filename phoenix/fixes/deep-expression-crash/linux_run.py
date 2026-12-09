"""Run test.py or limits.py against a Linux build tree, inside a Linux container (issue 739).

    python3 linux_run.py <build tree>/gen/Release/firebird <port> test|limits [shape ...]

Runs in the build container (fb9280 here) with this folder and a copy of the Mac's pure-Python
firebird-driver on PYTHONPATH (PROTOCOL_BUFFERS_PYTHON_IMPLEMENTATION=python). Sets the tree up
as a server on <port> with the local test credentials, starts it, and restarts it after a crash,
like qa.sh does on the Mac.
"""
import os
import signal
import subprocess
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import test as t  # noqa: E402
import limits  # noqa: E402

ROOT = Path(sys.argv[1]).resolve()
PORT = sys.argv[2]
ENV = dict(os.environ, FIREBIRD=str(ROOT), LD_LIBRARY_PATH=str(ROOT / "lib"))
ENV.pop("FIREBIRD_BOOT_BUILD", None)
PIDFILE = ROOT / "dec-server.pid"


def setup():
    conf = ROOT / "firebird.conf"
    lines = [x for x in conf.read_text().splitlines() if not x.startswith(("RemoteServicePort", "WireCrypt"))]
    conf.write_text("\n".join(lines + [f"RemoteServicePort = {PORT}", "WireCrypt = Enabled", ""]))
    subprocess.run([str(ROOT / "bin/isql"), "-q", "-user", "sysdba", str(ROOT / "security6.fdb")],
                   input="create or alter user SYSDBA password 'masterkey';\ncommit;\n", text=True, env=ENV,
                   capture_output=True)


def stop():
    if PIDFILE.exists():
        try:
            os.kill(int(PIDFILE.read_text()), signal.SIGKILL)
        except ProcessLookupError:
            pass
        PIDFILE.unlink()
    time.sleep(1)


def restart():
    stop()
    p = subprocess.Popen([str(ROOT / "bin/firebird")], env=ENV, stdout=subprocess.DEVNULL,
                         stderr=subprocess.DEVNULL, start_new_session=True)
    PIDFILE.write_text(str(p.pid))
    for _ in range(50):
        time.sleep(0.2)
        if subprocess.run(["bash", "-c", f"echo > /dev/tcp/127.0.0.1/{PORT}"], capture_output=True).returncode == 0:
            return


def main():
    setup()
    t.configure(ROOT, client_library=ROOT / "lib/libfbclient.so")
    t.restart = restart
    restart()
    t.create_database(t.DB, overwrite=True, **t.USER).close()
    try:
        if sys.argv[3] == "test":
            failed = 0
            for name, sql, (kind, want) in t.CASES:
                if name == "parens-20k":  # runs the Linux server out of memory, fixed or not (2026-12-04)
                    continue
                got_kind, got = t.run(sql)
                if not t.server_alive():
                    status, shown = "FAIL", "CRASH - the server process died"
                    restart()
                else:
                    ok = t.judge(kind, want, got_kind, got)
                    status, shown = ("PASS" if ok else "FAIL"), f"{got_kind}: {str(got)[:110]}"
                failed += status == "FAIL"
                print(f"{status}  {name:<11} {shown}", flush=True)
            print(f"{failed} failed")
        else:
            sys.argv = [sys.argv[0], str(ROOT)] + sys.argv[4:]
            limits.t.configure = lambda root: None  # already configured
            limits.main()
    finally:
        stop()


if __name__ == "__main__":
    main()
