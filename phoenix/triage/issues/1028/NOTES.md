# #1028 Short parameter/variable syntax for SPs - notes

Not shipped on 6.0.0.2535. Both `declare variable i1, i2 integer;` and `create procedure p (p1, p2 integer)` are syntax errors (`Token unknown`, the comma).

No comment upstream: it is a feature request, and design talk belongs on firebird-devel.
