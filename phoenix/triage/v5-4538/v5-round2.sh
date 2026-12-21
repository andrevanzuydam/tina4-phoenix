#!/bin/bash
unset FIREBIRD_BOOT_BUILD
T="1_none_capacity.sql 2_no_charset_source.sql 3_nchar.sql 4_view.sql 5_domain_and_collation.sql 6_computed.sql 7_expression_index.sql 8_default_none.sql"
bash /work/v5-sql/rev.sh v5-base domidx.sql
for d in v5-full m6-fix v5-fulld m6-fixd; do cd /work/$d; echo "== $(date +%T) building $d"
 if [ ! -f gen/Makefile ]; then ./autogen.sh --enable-developer --enable-binreloc --prefix=/opt/firebird > /work/$d-conf.log 2>&1; fi
 make -j7 > /work/$d-make3.log 2>&1 || { echo "BUILD FAILED $d"; grep -m5 "error" /work/$d-make3.log; tail -4 /work/$d-make3.log; continue; }
 bash /work/v5-sql/matrix.sh $d; bash /work/v5-sql/rev.sh $d $T; case $d in m6*) bash /work/v5-sql/rev.sh $d 9_collate_only.sql 10_local_temporary.sql 11_package_constant.sql;; esac
 bash /work/v5-sql/gen.sh $d type; done
for b in m6-base; do bash /work/v5-sql/rev.sh $b 9_collate_only.sql 10_local_temporary.sql 11_package_constant.sql; done
echo "== $(date +%T) round 2 done"
