"""Call isc_event_block() directly and show the event parameter buffer it builds."""
import ctypes, os, platform, sys
from ctypes import POINTER, c_char_p, c_ubyte, c_ushort, c_long, c_int
lib = ctypes.CDLL(os.path.expanduser("~/.local/firebird6/server/lib/libfbclient.dylib"))
UCHARPP = POINTER(POINTER(c_ubyte))
names = [b"phoenix"]
def show(tag, length, buf):
    raw = bytes(ctypes.cast(buf, POINTER(c_ubyte * length)).contents) if length > 0 else b""
    print(f"{tag:<34} length {length:<4} names in buffer: {[n for n in names if n in raw]}  {raw[:40]!r}")
mode = sys.argv[1]
eb, rb = POINTER(c_ubyte)(), POINTER(c_ubyte)()
if mode == "fixed":
    # what firebird-driver does: one prototype, every name added as a fixed argument
    f = lib.isc_event_block
    f.restype = c_long
    f.argtypes = [UCHARPP, UCHARPP, c_ushort] + [c_char_p] * len(names)
    n = f(ctypes.byref(eb), ctypes.byref(rb), len(names), *names)
else:
    # variadic: argtypes only for the three fixed parameters, names passed past them
    f = lib.isc_event_block
    f.restype = c_long
    f.argtypes = [UCHARPP, UCHARPP, c_ushort]
    n = f(ctypes.byref(eb), ctypes.byref(rb), len(names), *[c_char_p(x) for x in names])
show(f"{mode} (Python {platform.python_version()})", n, eb)
