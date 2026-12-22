# AGENTS.md

## Testing

To test these rules, there are real tests - those can be executed via:

`cd tests && bazel test //...`

The settings for the used operating system and compiler (e.g. the C++ standard) are applied automatically
(see `common --enable_platform_specific_config` in `tests/.bazelrc`).

Besides real tests, there are also some test projects located in the tests folder.

A minimal criterion for changes and modifications to this codebase is to ensure that
the projects in the tests folder can be built without any problems, i.e.:

```shell
bazel build //hello_world:hello_world
bazel build //horch:main
bazel build //moc_test:main
bazel build //qml_demo:qt_demo
bazel build //uic_demo:main
```

You should also be able to run this binary:

```shell
bazel run //moc_test:main
```

The following command should print the current used version of Qt:

```shell
bazel run //version_test:version_test
```

Furthermore, the following test should succeed:

```shell
bazel test //...
```

You can also run the following targets:

```shell
bazel run //hello_world:hello_world
```

This should show a window that shows the current used Qt version.
Once the user closes the window, the application will end.

To test another supported Qt version (see `extension/qt_versions.bzl`), change the version in `qt.install(version = ...)` of `tests/MODULE.bazel`.

### Testing source builds (`qt.compile`)

To test building Qt from source (using the hermetic LLVM toolchain), run from `tests_source`:

```shell
cd tests_source
bazel test @rules_qt_tests//... //licenses:all
bazel run @rules_qt_tests//version_test:version_test
```

To test another source-build Qt version (see `extension/qt_src/versions.bzl`), change `version` in `qt.compile(...)` of `tests_source/MODULE.bazel`.

## Adding a Qt version

### Prebuilt (`qt.install`)

`python3 extension/versions/generate.py <version>` generates `extension/versions/<version>.bzl` (download paths and SHA-256 of all Qt archives).
Afterwards, add the version to `extension/qt_versions.bzl` (and update `DEFAULT_QT_VERSION` for a new LTS release).
Update the Qt versions (`qt`) in the CI matrix (`.github/workflows/bazel_build.yml`) and in `tests/MODULE.bazel` accordingly.
Only LTS releases of Qt are supported for `qt.install`.

### From source (`qt.compile`)

`qt.compile` supports LTS releases plus releases shipped by supported major Linux distributions (e.g., 6.10.2 for Ubuntu 26.04 / Fedora 44).

1. Run `python3 extension/qt_src/generate_sources.py <version>` to generate `extension/qt_src/sources/<version>.bzl`.
2. Load and register the new version in `SOURCES` in `extension/qt_src/versions.bzl`.
3. Run `python3 extension/qt_src/check_drift.py <version> --suggest` to see how the source tree differs from the base overlay (6.10.2).
4. Add `extension/qt_src/deltas/<version>.bzl` (and any needed snippets under `extension/qt_src/deltas/<version>/<component>/`), register it in `DELTAS` in `extension/qt_src/versions.bzl`, and verify `check_drift.py <version>` reports 0 missing files.
5. Verify `cd tests_source && bazel test @rules_qt_tests//... //licenses:all` and add the version to the `test_source` matrix in `.github/workflows/bazel_build.yml`.
