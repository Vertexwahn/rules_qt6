# Deltas between Qt versions

The overlays (`../overlays/<component>/`) are written for one Qt version: the first one in
`SOURCES` of `../versions.bzl`. For each other version, `<version>.bzl` here says how its source
tree differs, so the overlays need no copy per version:

```starlark
DELTAS = {
    "<component>": {      # or "qt", the helper rules (../defs)
        # A file or directory that moved: the old path is linked to the new one in the
        # repository, so the overlay is unchanged.
        "remap": {"<old path>": "<new path>"},
        # Files that no longer exist: their `"path",` lines are dropped from the overlay.
        "remove": ["<path>"],
        # Files that were renamed: `"old"` becomes `"new"` wherever the overlay names it.
        "rename": {"<old path>": "<new path>"},
        # New files (or any other list entry, e.g. a dependency): added after the line
        # `"<anchor>",` (one line in the overlay only, named as in the overlay, before any
        # rename), so they land in the same list, or the same select() branch, as the anchor.
        # `<attribute>:<anchor path>` only matches in that attribute (or top-level variable),
        # e.g. `moc_hdrs:src/foo_p.h` when `hdrs` names the header too.
        "add": {"<anchor path>": ["<new path>"]},
        # Any other text: replaced wherever it occurs in the overlay.
        "replace": {"<text>": "<new text>"},
        # Raw lines (e.g. `#define QT_FEATURE_foo -1` of a config header): added before
        # every line that equals the anchor line (e.g. `#endif // QTCORE_CONFIG_P_H`).
        "lines": {"<anchor line>": ["<line>"]},
        # Targets that changed too much for the edits above: dropped from the root BUILD
        # file (by name) before the other deltas apply, and usually defined again by a
        # snippet of `append`.
        "drop": ["<target>"],
        # BUILD snippets in deltas/<version>/<component>/, appended to the root BUILD file.
        "append": ["<file>.bazel"],
    },
}
```

The deltas edit the overlay's BUILD and `.bzl` files line by line, when the repository is
fetched. They need no change to the overlay itself, and every delta must still match
something: one that does not fails the fetch, so stale deltas cannot pile up. The files must
stay plain dictionary literals: `../check_drift.py` reads them too.

## Adding a Qt version

1. `python3 extension/qt_src/generate_sources.py <version>` writes `sources/<version>.bzl`.
2. Add the version to `SOURCES` in `versions.bzl`.
3. `python3 extension/qt_src/check_drift.py <version>` lists, per component, the named files
   that are missing in the new version and the new sources that CMake builds but the overlay
   does not name. Write `deltas/<version>.bzl` (and add it to `DELTAS` in `versions.bzl`)
   until it reports nothing that the build needs.
4. Build every component with the new version (see `tests_source/`), and add the version to
   the CI matrix.

## What check_drift.py does not see

`check_drift.py` compares file lists. A build of the new version still finds these:

* **Config features**: a new `QT_CONFIG(foo)` with no `#define QT_FEATURE_foo` in the hand
  written config headers is a compile error (a division by zero). Add the feature with `lines`.
* **Included moc files**: a source that starts to `#include "<stem>.moc"` must be in
  `moc_srcs`; a header that gains `Q_OBJECT` must be in `moc_hdrs`.
* **Repository-wide defines**: `QT_EXTRA_INTERNAL_TARGET_DEFINES` in each component's
  `.cmake.conf` (e.g. `QT_NO_URL_CAST_FROM_STRING`) changes between versions. The overlays only
  add the ones that the code needs to compile.
* **New modules**: a directory that became a module of its own (an exports header, private
  headers) needs its sync headers target: `drop` the target and `append` a snippet.

## Notes per version

* **6.8.3**: on Linux, Qt is built for X11 (xcb) only. Its Wayland client is part of
  qtwayland (it moved into qtbase in Qt 6.10), and rules_qt only builds the Wayland client of
  qtbase.
