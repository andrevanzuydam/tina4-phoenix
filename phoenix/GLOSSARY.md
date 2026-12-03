# Glossary

- **Careful write** - Firebird's way of staying consistent without a log. Pages are written to disk in an order that never leaves a pointer aimed at a page that isn't there yet, so a crash can only leave orphaned space behind, never a broken database.
- **Forced writes** - a per-database Firebird setting. When it's on, the database file is opened with `O_DSYNC` and every page write waits for the disk; when it's off, writes land in the operating system cache and the disk catches up later.
- **Group commit** - batching many transactions' commits into one flush of the write-ahead log. Postgres does this; Firebird has no write-ahead log to batch.
- **Header page** - page 0 of a Firebird database. It holds the next transaction number, so every transaction start touches it.
- **ICU (International Components for Unicode)** - the library that knows how text sorts and compares in every language, and Firebird's source of time zone rules since version 4. Its data file is 29 MB of the 82 MB Firebird 6 install, and most applications need a sliver of it.
- **IPL / IDPL (InterBase Public License / Initial Developer's Public License)** - Firebird's licences. Both are per-file: change a file and that change has to be published under the same licence.
- **Lock manager** - the Firebird component that hands out page and object locks between connections. It's a single shared table.
- **MGA (multi-generational architecture)** - Firebird's name for multi-version concurrency. An update leaves the old version of a row behind so readers carry on without blocking writers.
- **MVCC (multi-version concurrency control)** - the general name for the same idea; Postgres uses it too.
- **Page space** - a set of pages with its own numbering. In Firebird 6 each tablespace is its own page space with its own page inventory and change-tracking pages.
- **PIP (page inventory page)** - the map of which pages are free. Every page allocation touches one.
- **Schema** - a namespace inside a database. New in Firebird 6, in Postgres since 7.3.
- **Snapshot build** - an automatic build of an upstream branch, published by the Firebird project before a release. Ours is `6.0.0.2535-d361290` from 2 December 2026.
- **SuperServer** - Firebird's single-process, multi-threaded server mode with one shared page cache.
- **Tablespace** - a separate file for some of a database's tables and indexes. New in Firebird 6 (`CREATE TABLESPACE ... FILE`), in Postgres since 8.0.
- **TIP (transaction inventory page)** - the pages that record whether each transaction committed, rolled back or is still running. Every commit writes to one.
- **WAL (write-ahead log)** - a log written and flushed before the data pages change. Postgres has one; Firebird doesn't.
