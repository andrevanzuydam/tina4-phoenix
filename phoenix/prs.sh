#!/usr/bin/env bash
# Live state of every fix on its way upstream: fork CI and firebird-qa per fix branch,
# then our pull requests on FirebirdSQL/firebird. The decisions live in phoenix/PRS.md.
# Usage: phoenix/prs.sh
set -uo pipefail

FORK=andrevanzuydam/tina4-phoenix
UPSTREAM=FirebirdSQL/firebird
AUTHOR=andrevanzuydam

run_line() { # workflow branch-filter
  gh run list --repo "$FORK" --workflow "$1" ${2:+--branch "$2"} --limit 1 \
    --json status,conclusion,displayTitle,url,createdAt \
    -q '.[] | "\(.status)/\(if (.conclusion // "") == "" then "-" else .conclusion end)  \(.createdAt[:16])  \(.url)"' 2>/dev/null
}

echo "== Fix branches on the fork =="
for b in $(gh api "repos/$FORK/branches?per_page=100" -q '.[].name | select(startswith("fix/"))'); do
  echo "-- $b ($(gh api "repos/$FORK/commits/$b" -q '.sha[:10]'))"
  echo "   CI   $(run_line main.yml "$b" || true)"
done

echo
echo "== firebird-qa runs (newest first; the branch is in the run's inputs) =="
gh run list --repo "$FORK" --workflow qa.yml --limit 5 \
  --json databaseId,status,conclusion,createdAt,url \
  -q '.[] | "\(.status)/\(if (.conclusion // "") == "" then "-" else .conclusion end)  \(.createdAt[:16])  \(.url)"'

echo
echo "== Our pull requests on $UPSTREAM =="
gh pr list --repo "$UPSTREAM" --author "$AUTHOR" --state all --limit 20 \
  --json number,title,state,reviewDecision,updatedAt,url \
  -q '.[] | "#\(.number) \(.state) \(.reviewDecision // "") \(.updatedAt[:10])  \(.title)\n   \(.url)"'
[ -z "$(gh pr list --repo "$UPSTREAM" --author "$AUTHOR" --state all --limit 1 -q '.[]' --json number)" ] && echo "(none yet)"

echo
echo "== Our pull requests on other Firebird repos =="
for repo in FirebirdSQL/firebird-qa FirebirdSQL/python3-driver; do
  gh pr list --repo "$repo" --author "$AUTHOR" --state all --limit 20 \
    --json number,title,state,reviewDecision,updatedAt,url \
    -q '.[] | "\(.state) \(.reviewDecision // "") \(.updatedAt[:10])  \(.title)\n   \(.url)"'
done
