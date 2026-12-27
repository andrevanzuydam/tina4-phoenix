# Comment draft for #9443 - NOT posted (waits for Andre)

---

Thanks for the clear reproduction. It crashes on master `1e3faa8d16` and since the metacache merge `cbc687dbe7`; its first parent gives the "unimplemented package" error, as 5.0 does.

The header-only ALTER PACKAGE re-runs CREATE/ALTER FUNCTION in two passes. The function's new cache version gets its mini scan between them, while the old body is still in RDB$FUNCTIONS, so it waits for a reload. The second pass then clears the body, and `Function::reload()` kept answering "repeat" on a NULL BLR, so the half-built version was used and `UdfCallNode::pass2` read its missing output format.

A fix is in #PRNUMBER: the reload finishes such a version as declared but not implemented, so the call raises the 5.0 error again. To try it before it's merged:

```
git fetch https://github.com/andrevanzuydam/tina4-phoenix fix/unimplemented-packaged-function
```

Prepared with help from Claude (AI); I reviewed it.
