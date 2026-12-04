#!/usr/bin/env bash
# Watch both.sh for hangs, then run master on the tests it hasn't reached yet.
R=/Users/mac/projects/phoenix-qa-runs; LOG=$R/both.log; QA=/Users/mac/projects/tina4-phoenix/phoenix/qa/qa.sh
E=/Users/mac/projects/phoenix-engines/master-182205ff3e
watch() {  # watch <log> <pid to wait for>
  while kill -0 "$2" 2>/dev/null; do
    sleep 60
    age=$(( $(date +%s) - $(stat -f %m "$1") ))
    if (( age > 900 )); then
      stuck=$(tail -1 "$1" | sed 's/ .*//')
      echo "$(date '+%F %T') no output for ${age}s, stuck on $stuck - killing pytest" | tee -a $R/hangs.txt
      pkill -9 -f "phoenix-qa-runs/venv/bin/pytest"
    fi
  done
}
watch $LOG "$(pgrep -f 'bash ./both.sh' | head -1)"
echo "== $(date '+%F %T') both.sh done; working out what master still has to run"
awk '/full-master: /,/full-master finished/' $LOG | grep -aoE '^tests/[^ ]+' | sort -u > $R/master-done.txt
awk '/full-params: /,/full-params finished/' $LOG | grep -aoE '^tests/[^ ]+' | sort -u > $R/params-ran.txt
comm -23 $R/params-ran.txt $R/master-done.txt > $R/master-rest.txt
echo "master ran $(wc -l < $R/master-done.txt), params ran $(wc -l < $R/params-ran.txt), master still to run $(wc -l < $R/master-rest.txt)"
$QA start $E
( $QA run $E full-master-rest $(cat $R/master-rest.txt) > $R/master-rest.log 2>&1; echo "== $(date '+%F %T') full-master-rest finished, pytest exit $?" >> $R/master-rest.log ) &
watch $R/master-rest.log $!
$QA stop $E
echo "== $(date '+%F %T') all done"
