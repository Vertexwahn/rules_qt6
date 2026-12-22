"""Helper macro for declaring Qt component licenses with @package_metadata."""

load("@package_metadata//licenses/rules:license.bzl", "license")
load("@package_metadata//rules:package_metadata.bzl", "package_metadata")
load("//:version.bzl", "QT_VERSION")

def qt_license(name, kinds, text = None, package_name = None, visibility = ["//visibility:public"]):
    """Declares a package_metadata target with one or more @package_metadata license attributes."""
    attrs = []
    for i, kind in enumerate(kinds):
        sub = "{}_{}".format(name, i)
        license(
            name = sub,
            kind = kind,
            text = text,
            visibility = visibility,
        )
        attrs.append(":" + sub)
    pkg = package_name or native.repository_name().lstrip("@").split("+")[-1]
    package_metadata(
        name = name,
        attributes = attrs,
        purl = "pkg:generic/{}@{}".format(pkg, QT_VERSION),
        visibility = visibility,
    )
