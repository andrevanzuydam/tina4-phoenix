I've tested this on 6.0.0.2535 and can't reproduce it. Mariuz suggested closing this in 2014, and this backs that up.

Users added through the Services API with non-ASCII first, middle and last names are stored intact, both with gsec and with firebird-driver's `add_user`. Reading them back from `SEC$USERS` over a UTF8 connection gives the same strings, and `Žluťoučký` is stored as 13 bytes, which is correct UTF-8.

The one thing not covered: this was a UTF-8 terminal on macOS. A Windows console with a legacy code page is the case most likely to still trip up.

Build: snapshot `d361290`, SuperServer, macOS arm64.

```
gsec -database localhost/3056:security.db -add T735_GSEC -pw ... \
     -fname 'Žluťoučký' -mname 'Ångström' -lname 'Müller-Ødegård'

SEC$USER_NAME     T735_GSEC
SEC$FIRST_NAME    Žluťoučký
SEC$MIDDLE_NAME   Ångström
SEC$LAST_NAME     Müller-Ødegård
FIRST_NAME_BYTES  13
```

Rechecked on master `9ee1900666` (6.0.0.2548), SuperServer, macOS arm64, on 2026-12-05: same result.

Checked with help from Claude (AI); I ran and reviewed the script and results.
