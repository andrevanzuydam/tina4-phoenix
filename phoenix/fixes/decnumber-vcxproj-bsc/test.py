"""Tests that the decNumber Visual Studio project names its own outputs (#7595).

    uv run --project phoenix/bench python phoenix/fixes/decnumber-vcxproj-bsc/test.py <source tree or git ref>

Reads extern/decNumber/msvc/decNumber_MSVC15.vcxproj from a source tree, or from a git ref of
/Users/mac/projects/tina4-phoenix-master when the argument isn't a directory. The project wrote its browse
information to libtommath.bsc in six configurations, copied from the libtommath project.
Exit code = failed cases.
"""
import subprocess
import sys
from pathlib import Path

PATH = "extern/decNumber/msvc/decNumber_MSVC15.vcxproj"
arg = sys.argv[1]
if Path(arg).is_dir():
    text = (Path(arg) / PATH).read_text(errors="replace")
else:
    text = subprocess.run(["git", "-C", "/Users/mac/projects/tina4-phoenix-master", "show", f"{arg}:{PATH}"],
                          capture_output=True, text=True).stdout
cases = [
    ("7595-no-libtommath", "libtommath" not in text, f"{text.count('libtommath')} mention(s)"),
    ("bsc-named-decnumber", text.count("decNumber.bsc</OutputFile>") == 6, f"{text.count('decNumber.bsc</OutputFile>')} of 6"),
    ("project-still-xml", text.lstrip("﻿").startswith("<?xml"), text[:20].strip()),
]
failed = 0
for name, ok, detail in cases:
    failed += not ok
    print(f"{'ok  ' if ok else 'FAIL'} {name}: {detail}")
print(f"{len(cases) - failed}/{len(cases)} passed")
sys.exit(failed)
