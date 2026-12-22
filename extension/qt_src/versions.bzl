"""Qt versions that `qt.compile` can build from source.

Building from source supports more versions than the prebuilt Qt of `qt.install`: the LTS
releases, plus the releases that major Linux distributions ship (6.10.2: Ubuntu 26.04 and
Fedora 44). To add a version, see "Adding a Qt version" in AGENTS.md.
"""

load("//extension/qt_src/deltas:6.11.2.bzl", DELTAS_6_11_2 = "DELTAS")
load("//extension/qt_src/deltas:6.12.1.bzl", DELTAS_6_12_1 = "DELTAS")
load("//extension/qt_src/deltas:6.8.3.bzl", DELTAS_6_8_3 = "DELTAS")
load("//extension/qt_src/deltas:6.9.3.bzl", DELTAS_6_9_3 = "DELTAS")
load("//extension/qt_src/sources:6.10.2.bzl", SOURCES_6_10_2 = "SOURCES")
load("//extension/qt_src/sources:6.11.2.bzl", SOURCES_6_11_2 = "SOURCES")
load("//extension/qt_src/sources:6.12.1.bzl", SOURCES_6_12_1 = "SOURCES")
load("//extension/qt_src/sources:6.8.3.bzl", SOURCES_6_8_3 = "SOURCES")
load("//extension/qt_src/sources:6.9.3.bzl", SOURCES_6_9_3 = "SOURCES")

# Qt version -> component -> source archive (struct(integrity, strip_prefix, urls)). The first
# version is the one the overlays are written for.
SOURCES = {
    "6.10.2": SOURCES_6_10_2,
    "6.11.2": SOURCES_6_11_2,
    "6.12.1": SOURCES_6_12_1,
    "6.8.3": SOURCES_6_8_3,
    "6.9.3": SOURCES_6_9_3,
}

# Qt version -> component -> how its source tree differs from the first version (see
# deltas/README.md). A version without differences has no entry.
DELTAS = {
    "6.11.2": DELTAS_6_11_2,
    "6.12.1": DELTAS_6_12_1,
    "6.8.3": DELTAS_6_8_3,
    "6.9.3": DELTAS_6_9_3,
}

SUPPORTED_VERSIONS = SOURCES.keys()
