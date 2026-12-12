# moc_source

This example shows how to use `moc_srcs` of `qt_cc_test` (and `qt_cc_library`) for a source file with Q_OBJECT
classes that includes its own moc output (`#include "moc_source_test.moc"`).

## How to test?

```shell
bazel test //moc_source:moc_source_test
```
