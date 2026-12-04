I've tested this on 6.0.0.2535 and it is still an issue with the built-in `CS_CZ` collation: `ch` sorts between `cc` and `cz` instead of between `hh` and `ii`. An ICU collation with `LOCALE=cs_CZ` sorts it correctly, so that's a way round it today.

Build: snapshot `d361290` (6.0.0.2535), SuperServer, macOS arm64.

```
CS_CZ (ISO8859_2): cc, ch, cz, hh, ii, kk
ICU cs_CZ (UTF8):  cc, cz, hh, ch, ii, kk      -- create collation cs_icu for utf8 from unicode 'LOCALE=cs_CZ'
```

Changing `CS_CZ` itself would change the order of existing indexes on it, so they'd need rebuilding.

Checked with help from Claude (AI); I ran and reviewed the script and results.
