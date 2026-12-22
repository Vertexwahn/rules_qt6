"""Checks the license kinds that package_metadata gathers for Qt built from source."""

import json
import os
import sys
import unittest

QTBASE_BINARY, SHIBOKEN_GENERATOR, PYSIDE_QTCORE = sys.argv[1:4]


def _resolve_short_path(short_path):
    """Resolves a Bazel File.short_path inside the test runfiles tree."""
    if short_path.startswith("../"):
        # External repo short_path: ../<repo>/<path> -> external/<repo>/<path> or ../<repo>/<path>
        rel = short_path[3:]
        for candidate in (os.path.join("..", rel), os.path.join("external", rel)):
            if os.path.exists(candidate):
                return candidate
    return short_path


def license_kinds(path):
    """Identifiers of all license kinds in a package_metadata licenses_used manifest."""
    names = set()
    with open(path) as f:
        manifest = json.load(f)
    for short_path in manifest.get("attribute_files", []):
        resolved = _resolve_short_path(short_path)
        with open(resolved) as af:
            data = json.load(af)
        kind = data.get("kind")
        if isinstance(kind, dict) and "identifier" in kind:
            names.add(kind["identifier"])
    return names


class LicenseTest(unittest.TestCase):
    def test_qtbase_binary_is_lgpl(self):
        kinds = license_kinds(QTBASE_BINARY)
        self.assertIn("LGPL-3.0-only", kinds)
        for kind in ("GPL-2.0-only", "GPL-3.0-only", "Qt-GPL-exception-1.0"):
            self.assertNotIn(kind, kinds)

    def test_shiboken_generator_has_the_qt_gpl_exception(self):
        kinds = license_kinds(SHIBOKEN_GENERATOR)
        self.assertIn("GPL-3.0-only", kinds)
        self.assertIn("Qt-GPL-exception-1.0", kinds)
        self.assertIn("LicenseRef-Qt-Commercial", kinds)

    def test_pyside_module_offers_commercial_lgpl_and_gpl(self):
        kinds = license_kinds(PYSIDE_QTCORE)
        for kind in ("LicenseRef-Qt-Commercial", "LGPL-3.0-only", "GPL-2.0-only", "GPL-3.0-only"):
            self.assertIn(kind, kinds)


if __name__ == "__main__":
    unittest.main(argv=sys.argv[:1])
