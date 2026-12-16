"""Checks the license kinds that rules_license gathers for Qt built from source."""

import json
import sys
import unittest

QTBASE_BINARY, SHIBOKEN_GENERATOR, PYSIDE_QTCORE = sys.argv[1:4]


def license_kinds(path):
    """Names of all license kinds in a licenses_used report."""
    names = set()

    def visit(value):
        if isinstance(value, dict):
            for kind in value.get("license_kinds", []):
                names.add(kind["name"])
            for child in value.values():
                visit(child)
        elif isinstance(value, list):
            for child in value:
                visit(child)

    with open(path) as f:
        visit(json.load(f))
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
