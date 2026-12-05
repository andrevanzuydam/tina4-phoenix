I've checked both places against master `9ee1900666` and they are no longer an issue - both tests have been rewritten since 2.5.2.

- `src/gpre/gpre.cpp`, the `-sql_dialect` switch: now `if (inp < 1 || inp > 3)` - rejects values outside 1..3, no longer always true.
- `src/jrd/ods.cpp`, the ODS check: now `majorVersion == ODS_VERSION && minorVersion >= ODS_RELEASED && minorVersion <= ODS_CURRENT`, with `ODS_RELEASED` = `ODS_CURRENT14_0` and `ODS_CURRENT` = `ODS_CURRENT14` - a proper range, no longer always false.

This is from reading the source; I didn't rebuild with `-Wlogical-op`.

Checked with help from Claude (AI); I read and reviewed both places myself.
