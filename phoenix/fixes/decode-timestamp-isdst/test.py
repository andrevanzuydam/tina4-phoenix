"""Tests for tm_isdst in isc_decode_timestamp / isc_decode_sql_date (#4214).

    uv run --project phoenix/bench python phoenix/fixes/decode-timestamp-isdst/test.py <engine root>

Calls the tree's libfbclient directly (ctypes), in a time zone with daylight saving (Europe/Berlin).
A struct tm from localtime() is encoded and decoded again; mktime() of the decoded struct must give
back the same moment - which needs tm_isdst to be -1 ("unknown, work it out"), not 0 ("no DST").
Exit code = failed cases.
"""
import ctypes
import os
import sys
import time
from pathlib import Path

os.environ["TZ"] = "Europe/Berlin"
time.tzset()

ROOT = Path(sys.argv[1]).resolve()
lib = ctypes.CDLL(str(ROOT / "lib/libfbclient.dylib"))


class TM(ctypes.Structure):  # macOS / glibc layout
    _fields_ = [("tm_sec", ctypes.c_int), ("tm_min", ctypes.c_int), ("tm_hour", ctypes.c_int),
                ("tm_mday", ctypes.c_int), ("tm_mon", ctypes.c_int), ("tm_year", ctypes.c_int),
                ("tm_wday", ctypes.c_int), ("tm_yday", ctypes.c_int), ("tm_isdst", ctypes.c_int),
                ("tm_gmtoff", ctypes.c_long), ("tm_zone", ctypes.c_char_p)]


class ISC_TIMESTAMP(ctypes.Structure):
    _fields_ = [("date", ctypes.c_int), ("time", ctypes.c_uint)]


libc = ctypes.CDLL(None)
libc.mktime.argtypes = [ctypes.POINTER(TM)]
libc.mktime.restype = ctypes.c_long
libc.localtime_r.argtypes = [ctypes.POINTER(ctypes.c_long), ctypes.POINTER(TM)]

CASES = [  # name, epoch seconds
    ("summer-noon", 1751364000),       # 2025-07-01 12:00 CEST
    ("summer-midnight", 1751320800),   # 2025-07-01 00:00 CEST
    ("winter-noon", 1736769600),       # 2025-01-13 13:00 CET
    ("dst-start-day", 1743300000),     # 2025-03-30, after the switch
    ("dst-end-day", 1761483600),       # 2025-10-26, after the switch back
]


def main():
    failed = 0
    for name, epoch in CASES:
        t = ctypes.c_long(epoch)
        local = TM()
        libc.localtime_r(ctypes.byref(t), ctypes.byref(local))
        ts = ISC_TIMESTAMP()
        lib.isc_encode_timestamp(ctypes.byref(local), ctypes.byref(ts))
        decoded = TM()
        lib.isc_decode_timestamp(ctypes.byref(ts), ctypes.byref(decoded))
        isdst = decoded.tm_isdst
        back = libc.mktime(ctypes.byref(decoded))
        ok = back == epoch and isdst == -1
        failed += not ok
        print(f"{'PASS' if ok else 'FAIL'}  {name:<16} tm_isdst {isdst:>2}, mktime {back} vs {epoch} ({back - epoch:+d} s)")
    # the date-only call too
    date_tm = TM()
    ts = ISC_TIMESTAMP()
    lib.isc_encode_timestamp(ctypes.byref(local), ctypes.byref(ts))
    lib.isc_decode_sql_date(ctypes.byref(ctypes.c_int(ts.date)), ctypes.byref(date_tm))
    ok = date_tm.tm_isdst == -1
    failed += not ok
    print(f"{'PASS' if ok else 'FAIL'}  {'sql-date':<16} tm_isdst {date_tm.tm_isdst:>2}")
    print(f"{len(CASES) + 1 - failed} passed, {failed} failed")
    return failed


if __name__ == "__main__":
    sys.exit(main())
