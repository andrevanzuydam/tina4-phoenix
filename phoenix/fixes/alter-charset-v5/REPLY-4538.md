@aafemt I agree that a new UTF8 database and a data pump is the better way to move a whole database. But I'd keep this ALTER and fix it in 5.0, because the same conversion already works there through a domain, with data in the table:

| `NOTE` is WIN1250 with rows in it | 5.0.5 (`e0329c7`) | 5.0.5 + `11dec10f9f` |
|---|---|---|
| `alter note type d_note` (a UTF8 domain) | converted | converted |
| `alter note type varchar(20) character set utf8` | **no change, no error** | converted |

After the ALTER the old rows read back with the right UTF8 bytes, and the index on the column gives the same counts as a natural scan. A primary key column is refused with an error.

One limit, the same for both forms: going the other way, from UTF8 to WIN1250, the ALTER is accepted even if a row doesn't fit, and reading that row fails.

@madorin is right about the crash: with only `11dec10f9f`, 5.0 crashes on the script from #9471. I have a fix for that, on 5.0 and on master, and can open the PRs if a backport is welcome.

Prepared with help from Claude (AI); I reviewed it.
