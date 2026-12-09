#!/usr/bin/env bash
# Every sweep this fix has collected, master against the fix: our sweep.sql and repro.sql,
# review r1's generated sweep (3 modes, prepare + EXECUTE STATEMENT values) and review r2's
# (4 modes + extra.sql). Prints one summary line per run; any "changed" above 0 is a failure.
#   sweep-all.sh <master root> <fix root> <out dir>
H=$(cd "$(dirname "$0")" && pwd); M=$1; F=$2; O=$3; mkdir -p "$O"
summ() { python3 "$H/r2-sweep/compare2.py" "$1" "$2" > "$3"; echo "$(grep -c '^CHANGED' "$3") changed, $(grep -c '^same' "$3") same, $(grep -c '^fixed' "$3") newly working, $(grep -c '^fails on both' "$3") fail on both"; }
for s in sweep repro; do
  "$H/run.sh" "$M" "$H/$s.sql" > "$O/$s-m.txt"; "$H/run.sh" "$F" "$H/$s.sql" > "$O/$s-f.txt"
  echo "== $s.sql: $(summ "$O/$s-m.txt" "$O/$s-f.txt" "$O/$s-cmp.txt")"
done
"$H/r1-sweep/rerun.sh" "$M" "$F" "$O/r1"
for mode in "sweep-r2 NONE NONE 3" "sweep-r2 NONE UTF8 3" "sweep-r2 UTF8 UTF8 3" "sweep-r2-d1 NONE NONE 1" "extra NONE NONE 3"; do
  set -- $mode
  "$H/r2-sweep/run2.sh" "$M" "$H/r2-sweep/$1.sql" $2 $3 $4 > "$O/$1-$2-$3-m.txt" || true
  "$H/r2-sweep/run2.sh" "$F" "$H/r2-sweep/$1.sql" $2 $3 $4 > "$O/$1-$2-$3-f.txt" || true
  echo "== r2 $1 db $2 attachment $3 dialect $4: $(summ "$O/$1-$2-$3-m.txt" "$O/$1-$2-$3-f.txt" "$O/$1-$2-$3-cmp.txt")"
done
for mode in "s1 NONE NONE 3" "s2 NONE NONE 3" "s2 NONE UTF8 3" "s2 NONE WIN1252 3" "s3 NONE NONE 1" "s4 NONE NONE 3" "s5 NONE NONE 3"; do
  set -- $mode
  "$H/r3-sweep/run2.sh" "$M" "$H/r3-sweep/$1.sql" $2 $3 $4 > "$O/r3-$1-$3-m.txt" || true
  "$H/r3-sweep/run2.sh" "$F" "$H/r3-sweep/$1.sql" $2 $3 $4 > "$O/r3-$1-$3-f.txt" || true
  echo "== r3 $1 db $2 attachment $3 dialect $4: $(summ "$O/r3-$1-$3-m.txt" "$O/r3-$1-$3-f.txt" "$O/r3-$1-$3-cmp.txt")"
done
for mode in "mysweep NONE NONE 3" "mysweep UTF8 UTF8 3" "d1 NONE NONE 1" "sib NONE NONE 3" "vals NONE NONE 3" "nn NONE NONE 3"; do
  set -- $mode
  "$H/r2-sweep/run2.sh" "$M" "$H/r4-sweep/$1.sql" $2 $3 $4 > "$O/r4-$1-$3-m.txt" || true
  "$H/r2-sweep/run2.sh" "$F" "$H/r4-sweep/$1.sql" $2 $3 $4 > "$O/r4-$1-$3-f.txt" || true
  echo "== r4 $1 db $2 attachment $3 dialect $4: $(summ "$O/r4-$1-$3-m.txt" "$O/r4-$1-$3-f.txt" "$O/r4-$1-$3-cmp.txt")"
done
for mode in "sweep5 NONE NONE 3" "sweep5 UTF8 NONE 3" "sweep5 WIN1252 NONE 3" "sweep5 NONE UTF8 3" "sweep5 NONE WIN1252 3" "sweep5-d1 NONE NONE 1" "extra5 NONE NONE 3" "types5 NONE NONE 3"; do
  set -- $mode
  "$H/r5-sweep/runch.sh" "$M" "$H/r5-sweep/$1.sql" $2 $3 $4 > "$O/r5-$1-$2-$3-m.txt" || true
  "$H/r5-sweep/runch.sh" "$F" "$H/r5-sweep/$1.sql" $2 $3 $4 > "$O/r5-$1-$2-$3-f.txt" || true
  echo "== r5 $1 db $2 connection $3 dialect $4: $(python3 "$H/r5-sweep/split.py" "$H/r5-sweep/$1.sql" "$O/r5-$1-$2-$3-m.txt" "$O/r5-$1-$2-$3-f.txt" | tail -2 | tr '\n' ' ')"
done
for mode in "s1 NONE NONE 3" "s1 UTF8 UTF8 3" "s1 WIN1252 UTF8 3" "s2 NONE UTF8 3" "s3 NONE NONE 3" "s4 NONE NONE 3" "s5 NONE NONE 1" "s6 NONE NONE 3"; do
  set -- $mode
  "$H/r6-sweep/run-ch.sh" "$M" "$H/r6-sweep/$1.sql" $2 $3 $4 > "$O/r6-$1-$2-$3-m.txt" || true
  "$H/r6-sweep/run-ch.sh" "$F" "$H/r6-sweep/$1.sql" $2 $3 $4 > "$O/r6-$1-$2-$3-f.txt" || true
  echo "== r6 $1 db $2 connection $3 dialect $4: $(summ "$O/r6-$1-$2-$3-m.txt" "$O/r6-$1-$2-$3-f.txt" "$O/r6-$1-$2-$3-cmp.txt")"
done
for mode in "s7 NONE NONE 3" "s7 WIN1252 UTF8 3" "s7 UTF8 WIN1252 3" "s7 NONE NONE 1" "ex NONE NONE 3" "cs NONE NONE 3" "cs NONE UTF8 3" "nest NONE NONE 3" "walk NONE NONE 3" "big NONE NONE 3"; do
  set -- $mode
  "$H/r7-sweep/run2.sh" "$M" "$H/r7-sweep/$1.sql" $2 $3 $4 > "$O/r7-$1-$2-$3-$4-m.txt" || true
  "$H/r7-sweep/run2.sh" "$F" "$H/r7-sweep/$1.sql" $2 $3 $4 > "$O/r7-$1-$2-$3-$4-f.txt" || true
  echo "== r7 $1 db $2 connection $3 dialect $4: $(summ "$O/r7-$1-$2-$3-$4-m.txt" "$O/r7-$1-$2-$3-$4-f.txt" "$O/r7-$1-$2-$3-$4-cmp.txt")"
done
for mode in "s1 NONE NONE 3" "s1 UTF8 UTF8 3" "s1 WIN1252 UTF8 3" "s1 NONE WIN1252 3" "s2 NONE NONE 3" "s3 NONE NONE 3" "s4 NONE NONE 3" "s5 NONE NONE 3" "s6 NONE NONE 3"; do
  set -- $mode
  "$H/r9-sweep/runch.sh" "$M" "$H/r9-sweep/$1.sql" $2 $3 $4 > "$O/r9-$1-$2-$3-$4-m.txt" || true
  "$H/r9-sweep/runch.sh" "$F" "$H/r9-sweep/$1.sql" $2 $3 $4 > "$O/r9-$1-$2-$3-$4-f.txt" || true
  echo "== r9 $1 db $2 connection $3 dialect $4: $(summ "$O/r9-$1-$2-$3-$4-m.txt" "$O/r9-$1-$2-$3-$4-f.txt" "$O/r9-$1-$2-$3-$4-cmp.txt")"
done
