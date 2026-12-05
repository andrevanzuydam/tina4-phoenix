# WITH CHECK OPTION on a view of a procedure crashes the engine (#3191)

**Problem.** `create view v2 as select rc from p where rc > 0 with check option`, where `p` is a selectable procedure, crashes the engine: SIGSEGV in `PASS1_make_context` called from `CreateAlterViewNode::createCheckTrigger`. Embedded, that's the client process; on a server it's every attachment. In 2010 it gave "Table unknown P". Measured on master `9ee1900666`: 4 of 9 cases crash ([red](view-check-option-procedure/red-2026-12-05.md)).

**Why.** The "Only one table allowed for VIEW WITH CHECK OPTION" check tests the parser's FROM item for `ProcedureSourceNode`, and the parser makes every name one, so a procedure passes it. The check triggers are then built against a source that isn't a relation.

**Fix.** The compiled contexts decide: if the source turned out to be a procedure, the view is refused with the existing "Only one table allowed for VIEW WITH CHECK OPTION" message. No new message.

**Proof.** [test.py](view-check-option-procedure/test.py), each case in its own database so a crash shows as isql's exit code:
- procedure with and without arguments, with an alias, and ALTER onto a procedure
- controls: a table (and its CHECK still enforced), a view on a view, and a procedure view without CHECK OPTION

4 crash on master, [green 9/9](view-check-option-procedure/green-2026-12-05.md). A view WITH CHECK OPTION over a procedure-based *view* is accepted today without a crash; that's left as it is.

**Branch.** `fix/view-check-option-procedure` (`6dadd4c278`), PR text in [PR.md](view-check-option-procedure/PR.md), not posted.
