D=$(for d in /opt/firebird /usr/local/firebird; do [ -d $d/bin ] && echo $d && break; done)
echo "DIR $D total $(du -sk $D | cut -f1) KB"
cd $D
find . -type f \( -name '*.so*' -o -path './bin/*' -o -name '*.dat' -o -name '*.res' -o -name '*.msg' -o -name '*.fdb' -o -name '*.zip' \) -printf '%s %p\n' 2>/dev/null | sort -n -r | head -25
echo "-- dirs"; du -sk * 2>/dev/null | sort -n -r | head -12
echo "-- ldd deps of engine/server (non-libc)"
for f in lib/libfbclient.so.* plugins/libEngine*.so bin/firebird bin/fbserver bin/fb_inet_server; do [ -f "$f" ] && ldd "$f" 2>/dev/null | awk '{print $1, $3}'; done | sort -u | grep -v -E "linux-vdso|ld-linux|libc.so|libm.so|libpthread|libdl.so|librt.so|libgcc_s|libstdc" 
echo "-- system ICU and other deps sizes"
for l in $(for f in plugins/libEngine*.so lib/libfbclient.so.* bin/firebird bin/fbserver; do [ -f "$f" ] && ldd "$f" 2>/dev/null | awk '{print $3}'; done | sort -u | grep '^/' ); do echo "$(stat -L -c %s $l) $l"; done | sort -n -r | head -15
ls /usr/lib/*/libicudata* /usr/lib/libicudata* 2>/dev/null | while read l; do echo "ICUDATA $(stat -L -c %s $l) $l"; done
