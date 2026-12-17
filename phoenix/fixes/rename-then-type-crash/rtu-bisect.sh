#!/bin/bash
# Bisect the UTF8 size error: 11dec10f9f (good for it, measured) .. master b84db08316 (bad).
cd ~/projects/phoenix-linux/dcc-bis
git bisect start b84db08316 11dec10f9f
git bisect run ../rtu-step.sh
git bisect log > ../rtu-bisect.log
git bisect reset
echo bisect done
