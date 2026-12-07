#!/bin/bash
# Runs inside the container: the #9280 script on one build, embedded, with N workers.
set -u
t=$1; n=$2
fb=/work/$t/gen/Release/firebird
grep -v '^ *\(Max\)\?ParallelWorkers' $fb/firebird.conf > /tmp/fb.conf; cp /tmp/fb.conf $fb/firebird.conf
printf 'ParallelWorkers = %s\nMaxParallelWorkers = 8\n' "$n" >> $fb/firebird.conf
rm -f /work/gh9280.fdb
export FIREBIRD=$fb LD_LIBRARY_PATH=$fb/lib
$fb/bin/isql -q -i /work/gh9280.sql 2>&1
rm -f /work/gh9280.fdb
