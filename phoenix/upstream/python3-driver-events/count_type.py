import ctypes, os, platform, sys
from ctypes import POINTER, c_ubyte, c_ushort, c_int, c_long, c_char_p, string_at
lib = ctypes.CDLL(os.path.expanduser("~/.local/firebird6/server/lib/libfbclient.dylib"))
PP = POINTER(POINTER(c_ubyte))
res = []
for name, t in (("ushort", c_ushort), ("int", c_int)):
    f = lib.isc_event_block; f.restype = c_long; f.argtypes = [PP, PP, t]
    eb, rb = POINTER(c_ubyte)(), POINTER(c_ubyte)()
    try:
        n = f(ctypes.byref(eb), ctypes.byref(rb), 2, c_char_p(b"phoenix"), c_char_p(b"ash"))
        res.append(f"{name}: {'ok' if string_at(eb, n) == b'\x01\x07phoenix\x00\x00\x00\x00\x03ash\x00\x00\x00\x00' else 'WRONG ' + repr(string_at(eb, n))}")
    except Exception as e:
        res.append(f"{name}: {e}")
print(f"{platform.python_version():<8} {os.path.realpath(sys.executable)[:60]:<60} " + "  ".join(res))
