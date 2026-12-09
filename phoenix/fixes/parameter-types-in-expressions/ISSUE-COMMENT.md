# Issue comments - drafts, not posted

On 2026-12-05 we told 547, 5748 and 6432 they were fixed on the fork (`e18c594953`). The release gate found that version changes results for statements that already work, so each needs a correction. **Posted 2026-12-09 after Andre's yes.**

## 547

A correction to my comment above: the fork's fix isn't ready. A review found that typing the `?` from the column beside it also changed the types, and in a few cases the results, of statements that already prepare today - `coalesce(n + ?, ?)` returned 2.50 instead of 2.501. I'm reworking it so only statements that fail today are touched, and I'll come back here with the PR once it's proven.

Prepared with help from Claude (AI); I reviewed it.

## 5748

A correction to my comment above: the `CAST` part of the fork's branch holds up, but the branch also carries the #547 work, which a review found changes results for statements that already work. So I've split the `CAST` part out onto its own branch, cut from current master, and it's going through our checks now. The PR will come here once it's proven.

Prepared with help from Claude (AI); I reviewed it.

## 6432

A correction to my comment above: I've taken this one out of the fork's fix. Reading the discussion again, Adriano and Dmitry see the right type differently (the parameter resolved on its own as `CHAR(0)`, against a default length), and my change picked a side and also changed types for `n = coalesce(?, 0)`, which prepares today. That's for you to decide, so I'll leave it here.

Prepared with help from Claude (AI); I reviewed it.
