# Cache-reuse fix (fix/ddl-reuses-scanned-version) - expected, written before building (2026-12-27)

| case | master (measured) | expected with the fix |
|---|---|---|
| s3-psql-then-udr.sql: PSQL ALTER then UDR ALTER in one transaction | crash | 6 in the transaction, after COMMIT and in a new attachment |
| ../../issues/9443/cases/o-two-alters-standalone-noauto.sql: ALTER (x, y) then (x, y, z) | "wrong number of arguments" twice | 6 and 6 |
| ../../issues/9443/cases/n-two-headers-noauto.sql: two header ALTERs | "wrong number of arguments" twice | 2F000 unimplemented twice |
| s1-two-att.steps (SuperServer), B after A commits | f(1,2,3) refused, f(1,2) = 3 | f(1,2,3) = 6, f(1,2) "wrong number of arguments" |
| ../failed-alter-rollback/t1-failed-alter.sql | 18 after COMMIT | unchanged (18): a different root |
| core_4155 (u1-core4155.sql) with the DROP PACKAGE BODY fix on top | 2F000 unimplemented | 1443 |
