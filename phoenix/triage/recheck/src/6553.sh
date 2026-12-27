#!/usr/bin/env bash
# Issue 6553: all binaries link libncurses, only isql needs it (report is Linux).
# Our log: On macOS only isql links a terminal library (otool); configure's AC_CHECK_LIB with an action doesn't add it to LIBS.
#   Linux not checked here.
# Expected now: otool -L on every Mach-O in bin/ and lib/ shows ncurses/termcap/libedit/readline only for isql.
#   Linux not checked (no Linux build here). Static check, no database.
R="${1:?engine root}"
echo "## 6553 on $R"
n=0
for f in "$R"/bin/* "$R"/lib/*.dylib "$R"/plugins/*.dylib; do
  [ -f "$f" ] || continue; file "$f" | grep -q Mach-O || continue; n=$((n+1))
  hits=$(otool -L "$f" 2>/dev/null | tail -n +2 | grep -iE "ncurses|curses|termcap|tinfo|libedit|readline" | awk '{print $1}' | tr '\n' ' ')
  [ -n "$hits" ] && echo "$(basename "$f"): $hits"
done
echo "Mach-O files checked: $n"
