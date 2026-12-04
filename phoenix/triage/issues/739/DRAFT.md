I've tested this on 6.0.0.2535 and it is still an issue on POSIX: the whole SuperServer process crashes. It looks like #8255 catches the stack overflow only on Windows (the SEH frame in `safePrepareRequest`), and on macOS and Linux nothing stops the recursion.

Build: snapshot `d361290` (6.0.0.2535), SuperServer, macOS arm64.

`select 1+1+...+1 from rdb$database` with 20,000 terms - the client gets "Error reading data from the connection" and the server process is gone. The crash report shows a stack guard hit (`EXC_BAD_ACCESS`, `SIGBUS`) in a chain of `ArithmeticNode::pass2` -> `ExprNode::pass2`, so preparing (parse and pass1) gets through and compiling the request runs out of stack.

Checked with help from Claude (AI); I ran and reviewed the script and results.
