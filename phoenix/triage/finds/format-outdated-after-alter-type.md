# Find: "Statement format outdated" after ALTER COLUMN TYPE, same attachment

Found 2026-12-07 by the view-domain fix work (round 2). Measured on master `427c899009`: a procedure that reads a view of a column, called in the same attachment after `ALTER TABLE ... ALTER COLUMN ... TYPE`, fails with "Statement format outdated" - also after domain -> domain and domain -> type. Not caused by fix/view-shared-implicit-domain (master does it with one view). Column field-source changes don't revalidate dependents. Nothing in PRS.md, LOG.md or upstream.

**Next (test first):** a script on 5.0.4 and master (old-red.sh) to tell a regression from an old bug; then the regression route (issue + bisect + test) or a needs check.
