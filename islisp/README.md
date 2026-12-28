# ISLISP

The small ISO standard Lisp, for a CoCo 3 with NitrOS-9 Level 2, a 6309 or a 6809. The [design](docs/design.md) says how it is made and how it was checked, the [reference manual](../docs/manuals/islisp/) describes every function and form, with examples, and says how the points were decided that the standard leaves open.

    > (defun square (x) (* x x))
    square
    > (mapcar #'square '(1 2 123456789))
    (1 4 15241578750190521)

`tools/build.sh` makes it, for this computer and for the CoCo; `tools/test.sh` runs the tests on both.
