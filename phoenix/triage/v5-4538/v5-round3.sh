#!/bin/bash
unset FIREBIRD_BOOT_BUILD
for d in v5-full v5-fulld; do cd /work/$d; make -j7 > /work/$d-make4.log 2>&1 || { echo "BUILD FAILED $d"; grep -m5 error /work/$d-make4.log; continue; }
bash /work/v5-sql/matrix.sh $d; bash /work/v5-sql/rev.sh $d 1_none_capacity.sql 2_no_charset_source.sql 3_nchar.sql 4_view.sql 5_domain_and_collation.sql 6_computed.sql 7_expression_index.sql 8_default_none.sql; bash /work/v5-sql/gen.sh $d type; bash /work/v5-sql/rev.sh $d q5.sql; done; echo done3
