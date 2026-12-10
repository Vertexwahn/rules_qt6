# qml_module

This example shows how to use `qt_qml_module` to make a QML module, as `qt_add_qml_module` does: a C++ type
(`Counter`, with QML_ELEMENT) and a .qml file (`Main.qml`) that uses it, in a static plugin that the test imports.

## How to test?

```shell
bazel test //qml_module:qml_module_test
```
