-- Issue 7963: SHOW; lists "SECURITY CLASses" but only SECCLAsses works.
-- Our log: Fixed - SHOW; lists only SECCLAsses on master.
-- Expected now: SHOW; output has no "SECURITY CLAS" line and has a SECCLAsses line.
show;
