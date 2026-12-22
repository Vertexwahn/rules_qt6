"""Test-only rule that gathers @package_metadata license files for a target."""

load("@package_metadata//providers:package_attribute_info.bzl", "PackageAttributeInfo")
load("@package_metadata//providers:package_metadata_info.bzl", "PackageMetadataInfo")

_CollectedMetadataInfo = provider(
    fields = {"files": "depset of package-attribute JSON files"},
)

def _gather_licenses_aspect_impl(target, ctx):
    direct = []
    transitive = []

    for meta_attr in ("package_metadata", "applicable_licenses"):
        for entry in getattr(ctx.rule.attr, meta_attr, []):
            if PackageMetadataInfo in entry:
                transitive.append(entry[PackageMetadataInfo].files)
            elif PackageAttributeInfo in entry:
                direct.append(entry[PackageAttributeInfo].attributes)

    for attr_name in dir(ctx.rule.attr):
        if attr_name in ("applicable_licenses", "package_metadata"):
            continue
        val = getattr(ctx.rule.attr, attr_name)
        if type(val) == "Target":
            if _CollectedMetadataInfo in val:
                transitive.append(val[_CollectedMetadataInfo].files)
        elif type(val) == "list":
            for item in val:
                if type(item) == "Target" and _CollectedMetadataInfo in item:
                    transitive.append(item[_CollectedMetadataInfo].files)
        elif type(val) == "dict":
            for k in val:
                if type(k) == "Target" and _CollectedMetadataInfo in k:
                    transitive.append(k[_CollectedMetadataInfo].files)

    return [_CollectedMetadataInfo(files = depset(direct = direct, transitive = transitive))]

_gather_licenses_aspect = aspect(
    implementation = _gather_licenses_aspect_impl,
    attr_aspects = ["*"],
)

def _licenses_used_impl(ctx):
    all_files = depset(
        transitive = [d[_CollectedMetadataInfo].files for d in ctx.attr.deps],
    )
    attr_files = [f for f in all_files.to_list() if f.basename.endswith(".package-attribute.json")]
    out = ctx.outputs.out
    ctx.actions.write(
        output = out,
        content = json.encode_indent({
            "attribute_files": sorted([f.short_path for f in attr_files]),
        }) + "\n",
    )
    return [
        DefaultInfo(
            files = depset([out]),
            runfiles = ctx.runfiles(files = [out] + attr_files),
        ),
    ]

licenses_used = rule(
    implementation = _licenses_used_impl,
    attrs = {
        "deps": attr.label_list(
            mandatory = True,
            aspects = [_gather_licenses_aspect],
        ),
        "out": attr.output(mandatory = True),
    },
)
