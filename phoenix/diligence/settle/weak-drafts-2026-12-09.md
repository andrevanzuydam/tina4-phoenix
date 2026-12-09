# The nine weak close-outs - posted 2026-12-09 on Andre's "Post all nine"

Each was settled with old builds on 2026-12-07; verdict first, then the comment as it would go up.

## #724 - WRONG - only flat if committing between updates; in one transaction still 2.5-4x slower; no commit; correction drafted, bug-or-design left to dimitr

[issue](https://github.com/FirebirdSQL/firebird/issues/724) · [posted](https://github.com/FirebirdSQL/firebird/issues/724#issuecomment-7546659989) · [settle notes](724.md)


> A correction to my comment above. I said the update takes the same time each time and that this can be closed, but my script committed after every update. Run the way you'd most likely run it, three times in one transaction, it still slows down:
>
> - **Same transaction, master (6.0.0.2550):** 1.35 s, 3.39 s, 5.52 s. 5.0.4 is the same, 1.11 s, 3.49 s, 5.27 s.
> - **Commit after each update:** 1.47 s, 2.18 s, 1.93 s, which is what I reported.
> - **Without the ALTER TABLE**, with the three columns there from the start, the same-transaction numbers are the same (1.18 s, 3.66 s, 6.77 s), so it's the repeated update in one transaction, not the added columns.
>
> That's isql, a WIN1254 database with the report's PXW_TURK columns, 500,000 rows, embedded, macOS arm64. It's a lot smaller than the 10-20x from 1.5, and I couldn't find a commit for this issue. The undo-log split for CORE-1575 (`e0db5f3ecd`) is the closest, but I can't run a build from before it. Whether the remaining 2.5-4x is expected for update-in-place is for you to say, I shouldn't have suggested closing it.
>
> Prepared with help from Claude (AI); I reviewed it.


## #2276 - WRONG - reporter's example green since 3.0 as a side effect of 4cb57947fd (CORE-3362); two UPDATE ... WHERE CURRENT OF in one FOR SELECT still give BLOB not found on 3.0.14, 5.0.4 and master

[issue](https://github.com/FirebirdSQL/firebird/issues/2276) · [posted](https://github.com/FirebirdSQL/firebird/issues/2276#issuecomment-7546661540) · [settle notes](2276.md)


> I said this was fixed, and that was too wide. The script from the report does pass on 3.0 and later, and fails on 2.5.9 with "BLOB not found". But that changed as a side effect of 4cb57947fd (CORE-3362, first in 3.0.0): a searched UPDATE in PSQL now gets its own savepoint, so the second update no longer lands in the same savepoint as the first.
>
> When both updates do share a savepoint, it still fails. Two positioned updates of the same row inside one FOR SELECT:
>
> ```sql
> execute block as
> begin
>   for select hid from his_temp as cursor c do
>   begin
>     update his_temp set hvalue = 'BLOB_1' where current of c;
>     update his_temp set hvalue = 'BLOB_2' where current of c;
>   end
> end
> ```
>
> With the same AFTER UPDATE trigger, that gives "BLOB not found" at the trigger on 3.0.14, 5.0.4 and master (6.0.0.2550). `verb_post` still garbage-collects the intermediate version before the AFTER trigger reads `old.hvalue`, as Vlad described. So it's still there, and please disregard my suggestion to close it. There's no test for this in firebird-qa; I can write one with the script above.
>
> Prepared with help from Claude (AI); I reviewed it.

**firebird-qa test (to offer):** `core_1847_test.py`, isql_act: the reporter's tables and trigger, then the positioned-update block above, expecting two rows BLOB_0/BLOB_1 once fixed (today: `BLOB not found`). Also pin the reporter's searched-update form, expecting BLOB_0/BLOB_1 (`>=3.0`).

## #735 - HOLDS - Latin-1 names fail on 2.5.9 ("Malformed string"), stored right on 5.0.4 and master; first in 3.0.0; Windows untested; gsec -display in a Latin-1 locale prints UTF-8 bytes

[issue](https://github.com/FirebirdSQL/firebird/issues/735) · [posted](https://github.com/FirebirdSQL/firebird/issues/735#issuecomment-7546663102) · [settle notes](735.md)


> A correction and the rest of the record for this one. My first test used a UTF-8 terminal, so the names were already UTF-8 and it never tried what the report is about, a client in a single-byte charset. I've run that now.
>
> - **Fixed by:** `e92f494e72` "Finished with conversions of all strings in both kinds of SPBs (attach/start) to UTF8", with `e0eda0c873` "Fixed use of UTF8 strings in services" on the server side. The client converts the user name fields from its own charset to UTF-8 before sending them, instead of the service attaching with UNICODE_FSS.
> - **First released in:** 3.0.0.
> - **Measured:** gsec, embedded, adding a user with Latin-1 first, middle and last names (`Müller`, `Ångström`, `Ødegård`) from an `en_US.ISO8859-1` locale. 2.5.9 refuses them with "Malformed string"; 5.0.4 and master (6.0.0.2550) on macOS store them as correct UTF-8 and `SEC$USERS` returns them intact. Windows, where the conversion goes through the ANSI code page, isn't tested. One small thing left: `gsec -display` in a Latin-1 locale prints the full name as UTF-8 bytes instead of converting it back.
> - **Test:** there's no test for this one; I can write one.
>
> Prepared with help from Claude (AI); I reviewed it.


## #4249 - HOLDS - CORE-5677, first in 3.0.3; red 2.5.9/3.0.1/3.0.2 with a reconnect ("cannot create index RDB$2"), green 3.0.3+; our one-session test couldn't show it - correction + standard shape

[issue](https://github.com/FirebirdSQL/firebird/issues/4249) · [posted](https://github.com/FirebirdSQL/firebird/issues/4249#issuecomment-7546664533) · [settle notes](4249.md)


> A correction to how I tested this, and the rest of the record:
>
> - My first test ran everything in one session, and that doesn't show the bug even on 2.5.9. The failure is in the next connection, as in the report. Run that way, it's fixed.
> - **Fixed by:** `caa21df151` "Fixed CORE-5677: RDB$PAGES is dirty after error after phase 3 of create_relation" (master: `3f62ad0e0a`). The failed CREATE TABLE left its pages in RDB$PAGES; the next connection then treated the next table as dropped and couldn't create its index. #5943 describes the same thing.
> - **First released in:** 3.0.3.
> - **Measured:** the report's DDL, commit, a new connection, then `create table t2 (x int unique)`, isql, embedded: "cannot create index RDB$2" on 2.5.9, 3.0.1 and 3.0.2; T2 created on 3.0.3, 3.0.4, 3.0.5, 3.0.8, 3.0.14, 4.0.7, 5.0.4 and master (6.0.0.2550). RDB$PAGES grows by two rows after the failed statement on 3.0.2 and not on 3.0.3.
> - **Test:** `core_2284_test.py` covers the leftover RDB$PAGES rows after a failed RECREATE TABLE. There's no test for this exact case (17 segments, then an index in the next connection); I can write one.
> - **Related:** #5943, #2710.
>
> Prepared with help from Claude (AI); I reviewed it.


## #2084 - HOLDS-COMMIT-READ - 2.5.9 gives line 6 col 29, 3.0.4+ give line 4 col 8; commit chosen by reading - no 3.0.0/3.0.1 build available; prove by building R3_0_0 and R3_0_1

[issue](https://github.com/FirebirdSQL/firebird/issues/2084) · [posted](https://github.com/FirebirdSQL/firebird/issues/2084#issuecomment-7546666094) · [settle notes](2084.md)


> To complete the record for this one:
>
> - **Fixed by:** `984f84acd6` "Backported bugfix for regression CORE-5183: line/column numbering may be twisted if alias.name syntax is used" (master: `8e81bd6fc3`). Nodes now take the position of their own first token instead of the lexer's last one, which had moved on when the parser backtracked through the derived table.
> - **First released in:** 3.0.1.
> - **Measured:** the statement from the report, isql, embedded: 2.5.9 still says line 6, column 29, and 3.0.4, 3.0.7, 3.0.9, 4.0.0, 5.0.4 and master (6.0.0.2550) all say line 4, column 8. I couldn't run 3.0.0, so picking this commit over the 2011 parser rework (`029d0e89a8`) comes from reading the code: 3.0.0 still set node positions from the lexer.
> - **Test:** there's no test for this one; I can write one. `core_5183_test.py` is the closest, without a derived table.
> - **Related:** #5464 (CORE-5183).
>
> Prepared with help from Claude (AI); I reviewed it.


## #2227 - HOLDS-6.0 - our varchar(9000) test hit the DDL pre-check, not the reporter's runtime key-size error; with his sizes red on 2.5.9-5.0.4, green on master; red not shown on a pre-merge 6.0 build; #8714's symptom is gone on master too - our #9414 text overstates the link

[issue](https://github.com/FirebirdSQL/firebird/issues/2227) · [posted](https://github.com/FirebirdSQL/firebird/issues/2227#issuecomment-7546667468) · [settle notes](2227.md)


> A correction to my earlier comment, and better evidence. My test used varchar(9000), which fails in the DDL check before the index is built, so it never reached the error in this report. With a key that passes that check but is too big for the page (varchar(2000) on a 4 KB page as in the report, or varchar(4000) on 8 KB, charset NONE), the second RECREATE still gives "object INDEX "CU" is in use", and the table can't be dropped until reconnect.
>
> - **Status:** fixed in master only; still present in 5.0.4.
> - **Fixed by:** 7736734e91 "WIP - take into an account states of an object" (metadata cache; `delete_index` no longer keeps an index use count), merged into master by cbc687dbe7.
> - **First released in:** not yet released; it will be 6.0.
> - **Measured:** isql, charset NONE. Red on 2.5.9 (SuperServer and SuperClassic), 3.0.8, 3.0.14, 4.0.7 and 5.0.4. Green on master 6.0.0.2550 (`427c899009`): both RECREATEs fail with the key-size error and `drop table` works.
> - **Test:** there's no test; I can write one (`core_1800_test.py`: the reporter's statements with a key between the page limit and 8 KB, expecting the key-size error twice and a clean drop on 6.0).
> - **Related:** #8714 is the same symptom after a foreign key error. That one is also gone on master when the FK check runs (a mismatched FK to a table committed earlier), but #8714's own script passes on master only because of #9414.
>
> Since it's only fixed for 6.0, I'll leave it to you whether this stays open for 5.0.
>
> Prepared with help from Claude (AI); I reviewed it.

## #3647 - HOLDS-6.0 - two isql sessions with working controls: red 2.5.9 (SC), 3.0.14 (SS+CS), 5.0.4; green master; trigger not the cause

[issue](https://github.com/FirebirdSQL/firebird/issues/3647) · [posted](https://github.com/FirebirdSQL/firebird/issues/3647#issuecomment-7546669055) · [settle notes](3647.md)


> A correction to my earlier comment: I tested this with the insert and the drop in one session, which can't show a lock held by another connection. Here it is again with two isql processes, the way it was reported.
>
> - **Status:** fixed in master only; still present in 5.0.4.
> - **Fixed by:** 7736734e91 "WIP - take into an account states of an object" (the metadata cache; DROP TABLE no longer needs an exclusive existence lock), merged into master by cbc687dbe7.
> - **First released in:** not yet released; it will be 6.0.
> - **Measured:** session 1 inserts into TESTIT, commits and stays connected; session 2 drops TESTIT. On 2.5.9 SuperClassic, 3.0.14 (Super and Classic) and 5.0.4 (Super and Classic) the drop waits until session 1 disconnects, and in a no-wait transaction (with `set autoddl off`) it fails with "object TABLE "TESTIT" is in use". On master 6.0.0.2550 (`427c899009`, Classic) it drops at once. To check the setup can see a conflict on master, CREATE INDEX on a table with another connection's uncommitted insert does fail there with "object TABLE ... is in use".
> - **Not the trigger:** the same table without the trigger is blocked the same way on 2.5.9 SuperClassic, 3.0.14 and 5.0.4, and on 2.5.9 SuperServer the table with the trigger drops fine. So up to 5.0 it's the general rule that a table another connection has used stays in use until that connection leaves.
> - **Test:** there's no test; I can write one (two connections: one inserts and stays connected, the other drops the table no-wait, expecting success on 6.0).
>
> One thing I noticed on master along the way: the drop also goes through while the other connection has an uncommitted insert into the table, and that connection's COMMIT still succeeds. 5.0.4 refuses that drop. Alex, is that intended with the new metadata cache?
>
> Prepared with help from Claude (AI); I reviewed it.

## #3908 - HOLDS-UNPROVEN - nothing ever fixed: the posted script never reaches the update (unbalanced quote); with it fixed NULL + 2 gives NULL everywhere; wording must be "doesn't reproduce" (as Alex found in 2011); real dialect-1 database not tried

[issue](https://github.com/FirebirdSQL/firebird/issues/3908) · [posted](https://github.com/FirebirdSQL/firebird/issues/3908#issuecomment-7546670567) · [settle notes](3908.md)


> To be accurate about this one: I said it was fixed, but nothing was changed for it. It doesn't reproduce, and it didn't for Alex on 2.0.5 in 2011 either.
>
> What I checked, in isql: with the insert's quote fixed, `update fu set fubar = fubar + 2` leaves NULL and isql carries on, on 2.5.9 (Classic and SuperServer), 3.0.14, 5.0.4 and master (6.0.0.2550). The script exactly as posted never gets to the update: `'fuie''` leaves the string open, and isql reports "Expected end of statement, encountered EOF" on 2.5.9 and master, with no abort. Without the message from the report I can't say what Ray saw.
>
> Prepared with help from Claude (AI); I reviewed it.


## #4177 - HOLDS-UNPROVEN - red on 2.5.9 (bugcheck 175, deadlock then hang on SS), green from 3.0.1 (Super and Classic); broader than GTTs (drop + recreate with self-referencing FK in one txn); no commit - 3.0.1 the oldest runnable

[issue](https://github.com/FirebirdSQL/firebird/issues/4177) · [posted](https://github.com/FirebirdSQL/firebird/issues/4177#issuecomment-7546672023) · [settle notes](4177.md)


> More on this one, because "fixed" needs more than a green run on master:
>
> - Through the report's statements in isql, it's still there on 2.5.9: Classic embedded bugchecks with "partner index description not found (175)", and SuperServer over localhost gives "deadlock" and then isql hangs.
> - It doesn't reproduce on 3.0.1, 3.0.2, 3.0.3, 3.0.4, 3.0.5 (Super and Classic), 3.0.8, 3.0.14, 4.0.7, 5.0.4 or master (6.0.0.2550).
> - It isn't specific to GTTs: on 2.5.9, `drop table` plus `create table` of the same name with a self-referencing FK in one transaction bugchecks the same way, and that's also clean from 3.0.1 on.
> - I couldn't find the commit that changed it. Nothing mentions CORE-3835, and the CORE-3925, CORE-4212 and CORE-4304 fixes don't explain it (3.0.1 is green before the first, and 2.5.9 has the other two and is still red). It went away somewhere in 3.0 development, which I can't narrow without a 3.0.0 build.
>
> Prepared with help from Claude (AI); I reviewed it.

