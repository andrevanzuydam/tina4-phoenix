# DROP PACKAGE BODY keeps running the old bodies in the dropping attachment (found 2026-12-27)

Found while testing #9443. Measured on master `1e3faa8d16`, embedded, scripts in
`../issues/9443/cases/` (g-drop, g2-drop-proc, g3-drop-reconnect, m-drop-call-rollback-noauto).

- After `DROP PACKAGE BODY pk_d; COMMIT;` the same attachment still runs the dropped bodies:
  `pk_d.f_n()` returns 18, `EXECUTE PROCEDURE pk_d.p_n` and `SELECT FROM pk_d.p_s` return 18.
- 5.0.4: "Cannot execute function/procedure ... of the unimplemented package" for all three.
- A new attachment gives the right error.

Cause (read in source): `DropPackageBodyNode::execute` (PackageNodes.epp) nulls the BLR of each
public function and procedure with MODIFY, which posts dfw_modify_function/procedure, but never calls
`MetadataCache::newVersion` for them, unlike CREATE/ALTER FUNCTION and the field-change code in
met.epp. The commit then has no new version to publish, and the old one stays.

Fix in progress: `fix/drop-package-body-cache` (slot m1215).
