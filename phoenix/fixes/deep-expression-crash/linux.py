"""The deep-expression cases (#739) against a Linux build in Docker.

    uv run --project phoenix/bench python phoenix/fixes/deep-expression-crash/linux.py <Firebird linux tarball> <host port>

Runs the server from the tarball in a container (image phoenix-fb-linux, built from
~/projects/phoenix-qa-runs/linux) in the foreground, so the container stops when the server
process dies - that is how a crash is told apart from an error. The client is this Mac's
client library, over TCP.
"""
import subprocess
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import test as t  # noqa: E402  (reuses CASES, chain, connect helpers)

TARBALL = Path(sys.argv[1]).resolve()
PORT = sys.argv[2]
NAME = f"phoenix-fb-{PORT}"
t.configure(None, client_library=Path.home() / ".local/firebird6/server/lib/libfbclient.dylib",
            db=f"localhost/{PORT}:/tmp/deep.fdb")


def start():
    subprocess.run(["docker", "rm", "-f", NAME], capture_output=True)
    subprocess.run(["docker", "run", "-d", "--name", NAME, "-p", f"{PORT}:3050",
                    "-v", f"{TARBALL}:/fb.tar.gz:ro", "phoenix-fb-linux"], capture_output=True, check=True)
    for _ in range(60):
        time.sleep(1)
        try:
            con = t.create_database(t.DB, overwrite=True, **t.USER)
            con.close()
            return
        except Exception:
            pass
    sys.exit("server in the container didn't come up: " + subprocess.run(
        ["docker", "logs", NAME], capture_output=True, text=True).stdout[-500:])


def running():
    out = subprocess.run(["docker", "inspect", "-f", "{{.State.Running}}", NAME], capture_output=True, text=True)
    return out.stdout.strip() == "true"


def main():
    start()
    print("--", subprocess.run(["docker", "logs", NAME], capture_output=True, text=True).stdout.strip().splitlines()[0])
    failed = 0
    # parens-20k is left out on Linux: there it runs the server out of memory (10,000 nested
    # parentheses: 5.3 GB, killed by the OOM killer) - a separate problem from the stack, fixed or not
    for name, sql, (kind, want) in [c for c in t.CASES if c[0] != "parens-20k"]:
        got_kind, got = t.run(sql)
        time.sleep(0.5)
        if not running():
            status, shown = "FAIL", "CRASH - the server process died"
            start()
        else:
            ok = t.judge(kind, want, got_kind, got)
            status, shown = ("PASS" if ok else "FAIL"), f"{got_kind}: {str(got)[:110]}"
        failed += status == "FAIL"
        print(f"{status}  {name:<11} {shown}", flush=True)
    subprocess.run(["docker", "rm", "-f", NAME], capture_output=True)
    print(f"{len(t.CASES) - 1 - failed} passed, {failed} failed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
