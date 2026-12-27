-- Issue 8132: WHERE (t1.c1 LIKE (-1 BETWEEN 2 AND t0.c1)) under RIGHT JOIN drops the row although the same expression in the select list is true.
-- Our log: Fixed - the WHERE now keeps the row the select list says is true (1).
-- Expected now: query 1 -> null, false; query 2 -> true; query 3 -> one row null, false.
create database '/tmp/triage-8132.fdb' user sysdba;
CREATE TABLE t0(c1 INT);
CREATE TABLE t1(c1 BOOLEAN);
INSERT INTO t1(c1) VALUES ( false);
commit;
SELECT * FROM t0 RIGHT  JOIN t1 ON true;
SELECT (t1.c1 LIKE (-1 BETWEEN 2 AND t0.c1)) FROM t0 RIGHT  JOIN t1 ON true;
SELECT * FROM t0 RIGHT  JOIN t1 ON true WHERE (t1.c1 LIKE (-1 BETWEEN 2 AND t0.c1));
SELECT count(*) as rows_where FROM t0 RIGHT  JOIN t1 ON true WHERE (t1.c1 LIKE (-1 BETWEEN 2 AND t0.c1));
