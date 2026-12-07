# Find: on master DROP TABLE goes through while another connection has an uncommitted insert

Found 2026-12-07 by the #3647 settle work (phoenix/diligence/settle/3647.md). Measured on master `427c899009`: session 1 inserts into T and doesn't commit; session 2 drops T (no wait) - it succeeds; session 1's COMMIT then succeeds and its row is gone with the table. 5.0.4 refuses the drop ("in use").

**Next (test first):** a firebird-qa test of the sequence, red on master and green on 5.0.4; bisect (likely the metadata cache merge cbc687dbe7 - not proven). Then, since the new cache may intend this, ask Alex on an issue with the test and bisect - a genuine "path isn't clear" case.
