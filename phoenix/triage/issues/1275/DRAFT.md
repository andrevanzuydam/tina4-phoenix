I've tested this on 6.0.0.2535 and it is no longer an issue. A user with ROLE_2 but no ADMIN OPTION on it gets an error both ways now, and the role stays granted.

Build: snapshot `d361290` (6.0.0.2535), SuperServer, macOS arm64.

```
as TMP_1275_U1: grant role_2 to user tmp_1275_u2: ERROR ... -user TMP_1275_U1 has no grant admin option on SQL role ROLE_2
as TMP_1275_U1: revoke role_2 from user tmp_1275_u2: ERROR ... -REVOKE failed | -TMP_1275_U1 is not grantor of ROLE on "ROLE_2" to "TMP_1275_U2".
after: ROLE_2 still granted to TMP_1275_U2
```

Rechecked on master `9ee1900666` (6.0.0.2548), SuperServer, macOS arm64, on 2026-12-05: same result.

Checked with help from Claude (AI); I ran and reviewed the script and results.
