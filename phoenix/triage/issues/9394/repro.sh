#!/usr/bin/env bash
# issue 9394: gbak restore of tables with several BLOB columns (batch buffer) and with >1000 BLOB columns.
# gbak/isql of one engine root, embedded or through a server: PREFIX=localhost/<port>: makes every
# database name remote (batch restore is only used over the network; <work dir> is then a server path).
# Usage: [PREFIX=localhost/3291:] repro.sh <engine root> [work dir]
set -u
R="${1:?engine root}"; W="${2:-$(mktemp -d)}"; X="${PREFIX:-}"; [[ -z "$X" ]] && mkdir -p "$W"; export FIREBIRD="$R"; unset FIREBIRD_BOOT_BUILD
ISQL=("$R/bin/isql" -q -user SYSDBA -password masterkey); GBAK=("$R/bin/gbak" -user SYSDBA -password masterkey)  # local test credentials
"$R/bin/isql" -z -q </dev/null 2>&1 | head -1
case_blobs() {  # $1 = number of blob columns, $2 = rows, $3 = KiB per blob
  local n=$1 rows=$2 kib=$3 cols="" sets="" i
  for i in $(seq 1 $n); do cols="$cols, b$i blob"; sets="$sets b$i = :b,"; done
  [[ -z "$X" ]] && rm -f "$W/src$n.fdb" "$W/dst$n.fdb"
  cat <<SQL | "${ISQL[@]}" 2>&1 | grep -v '^$'
create database '$X$W/src$n.fdb' page_size 8192;
create table t (id integer$cols);
commit;
set term ^;
execute block as
  declare r int = 0; declare k int; declare b blob sub_type binary;
begin
  b = ''; k = 0;
  while (k < $kib) do begin b = b || rpad('', 1024, 'x'); k = k + 1; end
  while (r < $rows) do begin
    insert into t (id) values (:r);
    update t set ${sets%,} where id = :r;
    r = r + 1;
  end
end^
set term ;^
commit;
set list on;
select count(*) as src_rows, octet_length(max(b1)) as b1_len from t;
SQL
  local bk="$W/b$n.fbk"; [[ -n "$X" ]] && bk="$(mktemp -d)/b.fbk"
  "${GBAK[@]}" -b "$X$W/src$n.fdb" "$bk"; echo "  $n blob cols x $rows rows x $kib KiB: backup rc=$? size=$(wc -c < "$bk" | tr -d ' ')"
  out=$("${GBAK[@]}" -rep "$bk" "$X$W/dst$n.fdb" 2>&1); rc=$?; rm -f "$bk"
  echo "  restore rc=$rc ${out:+[$(echo "$out" | tr '\n' ' ')]}"
  [[ $rc -eq 0 ]] && printf "set list on;\nselect count(*) as dst_rows from t;\n" | "${ISQL[@]}" "$X$W/dst$n.fdb" | grep -v '^$'
}
echo "== control: 1 blob column"; case_blobs 1 70 950
echo "== 4 blob columns"; case_blobs 4 70 950
echo "== 1001 blob columns, 1 row, 1 KiB"; case_blobs 1001 1 1
[[ -z "$X" ]] && rm -f "$W"/src*.fdb "$W"/dst*.fdb
