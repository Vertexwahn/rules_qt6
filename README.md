
<!--
SPDX-FileCopyrightText: 2022-2026 Julian Amann <dev@vertexwahn.de>
SPDX-License-Identifier: Apache-2.0
-->

[![Support Ukraine](https://img.shields.io/badge/Support-Ukraine-005BBB?labelColor=FFD500)](https://novaukraine.org/) [<img src="docs/logo/bazel_logo.svg" alt="Bazel logo" width="24" height="24" />](https://bazel.build/) [<img src="docs/logo/qt-svgrepo-com.svg" alt="Qt logo" width="24" height="24" />](https://www.qt.io/product/qt6)

# Bazel rules for Qt6

## Quick start

This project uses [Bazel](https://bazel.build/) as a build system.
The current used version of Bazel is defined in [.bazelversion](tests/.bazelversion).

**Prerequisites:**

The following tools should be installed:
- [Git](https://git-scm.com/)
- [Bazel](https://bazel.build/install)
- A C++ compiler (GCC, Visual Studio, Clang, etc.)

On Linux, you also need to install the following system packages, which provide the symbols needed for linking
(the CI installs the same list). Without them, linking fails with errors like
`libEGL.so.1, needed by libQt6Gui.so, not found`:

```shell
sudo apt-get update && \
sudo apt-get install -y  \
  libegl-dev \
  libegl1-mesa-dev \
  libfontconfig1-dev \
  libgl-dev \
  libgl1-mesa-dev \
  libpcsclite-dev \
  libpulse-dev \
  libva-dev \
  libx11-xcb-dev \
  libxcb-cursor-dev \
  libxcb-icccm4-dev \
  libxcb-image0-dev \
  libxcb-keysyms1-dev \
  libxcb-randr0-dev \
  libxcb-render-util0-dev \
  libxcb-shape0-dev \
  libxcb-sync-dev \
  libxcb-xfixes0-dev \
  libxkbcommon-dev \
  libxkbcommon-x11-dev
```

**Checkout, build, and run:**

```shell
git clone https://github.com/Vertexwahn/rules_qt6
cd rules_qt6/tests
bazel run //hello_world:hello_world
```

**Expected output**

The expected output should be similar (depending on your platform) to the following screenshots:

*Windows*

![Screenshot of HelloWorld demo on Windows 11](/docs/screenshots/hello_world_Windows11.png)

*Ubuntu*

![Screenshot of HelloWorld demo on Ubuntu 26.04](/docs/screenshots/hello_world_Ubuntu26.04.png)

*macOS*

![Screenshot of HelloWorld demo on macOS](/docs/screenshots/hello_world_macOS15_M1.png)

**More Examples**

More examples can be found in the [tests](tests) directory.

## Goal 

The goal of these rules is to be able to build [Qt6](https://www.qt.io/product/qt6) applications using [Bazel](https://bazel.build/) on **Linux**, **macOS** and **Windows** without the need to preinstall Qt6. 
All the magic to set up Qt6 should be done by Bazel with as little effort as possible.

## Why rules and not a simple dependency?

To get Qt working with C++, you need different tools, e.g., the Meta-Object Compiler (moc).
This is needed since Qt introduces some language extensions to C++, such as the signal & slot concept.
There is also the User Interface Compiler (uic), Resource Compiler (rcc), and translation tools.
To get all of those things working, Qt is a bit more than a simple third-party dependency.
The idea of this project is to introduce own rules that simplify the usage of Qt using Bazel.

## Current status

These rules require Bazel 8 or newer and are tested with Bazel 9.x and 8.x (see [CI](.github/workflows/bazel_build.yml)).
If you need support for older versions of Bazel, please check out an older state of this repository.
Initially, this repository had support for Bazel 4.x.

When using these rules, a prebuilt version of Qt is fetched from [download.qt.io](https://download.qt.io/) -
only for the platforms that a build needs.
Previously a prebuilt version of Qt was fetched from [vertexwahn.de](https://vertexwahn.de/) (this approach was taken for example in release 0.0.4 of these rules).

Supported Qt versions:

| Qt version | Prebuilt (`qt.install`) | From source (`qt.compile`) | Notes                                          |
| ---------- | ----------------------- | -------------------------- | ---------------------------------------------- |
| 6.12.1     | Yes (default)           | Yes                        | Newest LTS release                             |
| 6.11.2     | No                      | Yes                        | Feature release                                |
| 6.10.2     | No                      | Yes                        | Ubuntu 26.04 / Fedora 44 system Qt (base)      |
| 6.9.3      | No                      | Yes                        | Feature release (xcb-only on Linux)            |
| 6.8.3      | Yes                     | Yes                        | Previous LTS release (xcb-only on Linux)       |

Supported platforms:

| Platform       | Qt repository       | Requirements                                                                           |
| -------------- | ------------------- | -------------------------------------------------------------------------------------- |
| Linux x86_64   | `qt_linux_x86_64`   | glibc 2.34 or newer (e.g. Ubuntu 24.04+, Debian 12+)                                   |
| Linux aarch64  | `qt_linux_aarch64`  | glibc 2.39 or newer (e.g. Ubuntu 24.04+, Debian 13+)                                   |
| macOS arm64    | `qt_mac_aarch64`    | macOS 14.4 or newer for Qt 6.12.1, macOS 12 or newer for Qt 6.8.3                      |
| macOS x86_64   | `qt_mac_x86_64`     | macOS 14.4 or newer for Qt 6.12.1, macOS 12 or newer for Qt 6.8.3                      |
| Windows x86_64 | `qt_windows_x86_64` | Visual Studio 2022 or newer (MSVC). Only Qt Base, Qt Declarative, Qt SVG and Qt 5 Compat |

On macOS, the Qt frameworks are built for a minimum macOS version (Qt 6.12.1: macOS 14.4).
If you set `--macos_minimum_os`, use this version or a newer one.
Otherwise, the linker warns `building for macOS-..., but linking with dylib '@rpath/QtCore.framework/Versions/A/QtCore' which was built for newer version 14.4`.

Qt 6 requires at least C++17. The default C++ toolchains of Bazel 8 and newer use C++17 on Linux and macOS.
With Visual Studio, you need to set `/std:c++17` (or newer) and `/Zc:__cplusplus` -
the [`.bazelrc`](tests/.bazelrc) of the tests shows the settings that are used to test these rules.

## Usage

Add to your `MODULE.bazel` file:

```starlark
bazel_dep(name = "rules_qt", version = "0.1.0")

# Optional - selects the Qt version (default: the newest supported Qt LTS release)
qt = use_extension("@rules_qt//extension:qt.bzl", "fetch")
qt.install(version = "6.12.1")
```

The Qt toolchains (moc, rcc, and uic) are registered by rules_qt. Use the rules in your `BUILD.bazel` files:

```starlark
load("@rules_qt//:qt.bzl", "qt_cc_binary")

qt_cc_binary(
    name = "hello_world",
    srcs = ["hello_world.cpp"],
    deps = [
        "@rules_qt//:qt_core",
        "@rules_qt//:qt_widgets",
    ],
)
```

`qt_cc_library` runs moc on its `hdrs` with the include paths, defines and headers of its `deps` (and its own `defines`
and `local_defines`) - macros from included headers, e.g. `namespace` macros around `Q_OBJECT` classes, are expanded
also in sandboxed builds.

Further options of `qt.install`:

- `qt.install(os = "windows", version = "6.8.3")` selects the Qt version for one platform
  (`linux_x86_64`, `linux_aarch64`, `macos`, or `windows`).
- `qt.install(base_urls = ["https://mirror.example.com/qtproject/online/qtsdkrepository/"])` downloads Qt from mirrors of
  https://download.qt.io/online/qtsdkrepository/.
- If you reference the Qt repositories directly in your `BUILD.bazel` files (e.g. `@qt_linux_x86_64//:plugins`),
  add them via `use_repo(qt, "qt_linux_x86_64")`.

Migrating from rules_qt 0.0.7 or older: the former usage
(`qt.install(name = ..., build_file = ..., os = ..., version = ..., windows_architecture = ...)` per platform) still works.
`build_file` values that point to rules_qt (e.g. `@rules_qt//extension:qt/6.8.3/linux_x86_64.BUILD`) are ignored -
you can remove them, as well as `register_toolchains("@rules_qt//tools:all")`.
Own BUILD files (`build_file` outside of rules_qt) still work - on Windows, they should provide a `qt_runtime` target
with the Qt DLLs that Qt plugins need at runtime (an empty one is added otherwise).
moc is now taken from the Qt toolchain like rcc and uic - own toolchains (`qt_toolchain`) have to provide it as well.
The `*_cmd` attributes of `qt_toolchain` are deprecated - use `moc`, `rcc`, and `uic`.

### Building Qt from source (`qt.compile`)

Instead of fetching prebuilt binaries with `qt.install`, you can build Qt (and optionally Shiboken6 / PySide6) hermetically from source using the `build` extension. For full hermeticity (no host compiler or Linux `apt` packages required, and seamless cross-compilation across Linux, macOS, and Windows), we strongly recommend pairing `qt.compile` with the BCR [`llvm`](https://registry.bazel.build/modules/llvm) (`hermetic-llvm`) toolchain in your root `MODULE.bazel`:

```starlark
# Setup hermetic LLVM toolchain

bazel_dep(name = "llvm", version = "0.8.28")

llvm = use_extension("@llvm//extensions:llvm.bzl", "llvm")
llvm.version(llvm_version = "21.1.8")
llvm.configure(targets = ["AArch64", "X86"])

register_toolchains("@llvm//toolchain:all")

# Setup Qt 6

bazel_dep(name = "rules_qt", version = "0.1.0")

qt = use_extension("@rules_qt//extension:qt.bzl", "build")
qt.compile(
    version = "6.12.1",
    components = [
        "qtbase",
        "qtdeclarative",
        # Optional: "pyside6", "shiboken6", "qtmultimedia", ...
    ],
)
# Optional: expose the @qt hub repo (provides @qt//<component>:<target>, e.g. @qt//pyside6:PySide6)
use_repo(qt, "qt")
```

And disable host C++ toolchain auto-detection in `.bazelrc`:

```
common --repo_env=BAZEL_DO_NOT_DETECT_CPP_TOOLCHAIN=1
common --incompatible_enable_cc_toolchain_resolution
```

Once a module calls `qt.compile`, all `@rules_qt//:qt_*` libraries, rules (`qt_cc_binary`, `qt_cc_library`, `qt_qml_module`, `qt_repc`, etc.), and the Qt toolchain switch automatically to the source build. Transitive component dependencies are resolved automatically.

- **Toolchain & full reference config:** Building from source requires Bazel 9+. See [`tests_source/MODULE.bazel`](tests_source/MODULE.bazel) and [`tests_source/.bazelrc`](tests_source/.bazelrc) for the complete working setup (including macOS SDK frameworks for macOS/cross-compile builds). No Linux system `apt` packages are needed.
- **Licensing:** Every component carries `package_metadata` license metadata matching its upstream `LICENSES/` files. Note that some Qt components are **GPL-3.0-only** (no LGPL option): `qtcharts`, `qtcoap`, `qtdatavis3d`, `qtgraphs`, `qtgrpc`, `qthttpserver`, `qtlottie`, `qtmqtt`, `qtnetworkauth`, and `qtquicktimeline` (and `qtquick3d`, `qtquick3dphysics`, `qtvirtualkeyboard` are GPL-3.0 for most of their code). Requesting those components pulls GPL-3.0-only code into your build.

#### Known issues

- **`qtmultimedia` / `qtspeech` (`ffmpeg`):** `ffmpeg@7.1.1.bcr.beta.15` in the BCR is missing `strip_include_prefix = "/"` on its libraries (breaking FFmpeg header lookup) and fails `-lpthread` autoconf probes on Windows. Waiting on [bazelbuild/bazel-central-registry#11868](https://github.com/bazelbuild/bazel-central-registry/pull/11868) (`ffmpeg@7.1.1.bcr.beta.16`).
- **Windows → macOS cross-compilation (`pkgutil`):** On Windows hosts, `pkgutil` extracts macOS SDK framework directory symlinks as file symlinks, so framework headers such as `<CoreFoundation/CoreFoundation.h>` fail to resolve. Waiting on [hermeticbuild/pkgutil#8](https://github.com/hermeticbuild/pkgutil/pull/8).

### Adding a new Qt version

For **prebuilt Qt** (`qt.install`), generate the download paths and SHA-256 hashes:

```shell
python3 extension/versions/generate.py 6.12.1
```

Afterwards, add the new version to [`extension/qt_versions.bzl`](extension/qt_versions.bzl)
and to the CI matrix ([`.github/workflows/bazel_build.yml`](.github/workflows/bazel_build.yml)).

For **from-source Qt** (`qt.compile`), generate the source archive manifest and check for file drift against the base overlay:

```shell
python3 extension/qt_src/generate_sources.py 6.11.2
python3 extension/qt_src/check_drift.py 6.11.2 --suggest
```

Register the version and its deltas (`extension/qt_src/deltas/<version>.bzl`) in [`extension/qt_src/versions.bzl`](extension/qt_src/versions.bzl) and add it to the `test_source` CI matrix. See [`AGENTS.md`](AGENTS.md) for the full checklist.

## Contributions are welcomed

Any improvements to the Qt6 build experience using Bazel are always welcome.
Maybe you have solved this problem already. 
In this case, 
I would appreciate it if you could share your efforts under some permissive license.
If you name no specific license, I assume you are fine with the current used license of this project (Apache 2.0 License).

## Related projects

| Project                                                                                               | Bzlmod Support | Platform Support      | Build Type  | Last Commit Checked      |
| ----------------------------------------------------------------------------------------------------- | -------------- | --------------------- | ----------- | ----------------- |
| [aabtop/rules_qt](https://github.com/aabtop/rules_qt)                                                 | no             | Windows, Linux        | Prebuild    | June 21, 2021     |
| [asymingt/qt_bazel_workspace](https://github.com/asymingt/qt_bazel_workspace)                         | yes            | Linux, macOS, Windows | From Source | October 26, 2026  |
| [bbreslauer/qt-bazel-example](https://github.com/bbreslauer/qt-bazel-example)                         | no             | Linux                 | Prebuild    | April 5, 2020     |
| [FirasRomaneh/QT5WithBazel](https://github.com/FirasRomaneh/QT5WithBazel)                             | no             | Linux                 | Prebuild    | August 2, 2022    |
| [gwkawano/bazel_qt](https://github.com/gwkawano/bazel_qt)                                             | no             | Linux                 | Prebuild    | June 5, 2020      |
| [jheaff1/rules_qt](https://github.com/jheaff1/rules_qt)                                               | no             | Linux, macOS, Windows | Prebuild    | June 19, 2023     |
| [justbuchanan/bazel_rules_qt](https://github.com/justbuchanan/bazel_rules_qt)                         | no             | Linux, macOS, Windows | Prebuild    | November 13, 2024 |
| [kklochkov/rules_qt](https://github.com/kklochkov/rules_qt)                                           | yes            | Linux, macOS          | Prebuild & From Source | July 25, 2026 |
| [The-OpenROAD-Project/qt_bazel_prebuilts](https://github.com/The-OpenROAD-Project/qt_bazel_prebuilts) | yes            | ???                   | From Source | Jul 15, 2025      |

The from-source Qt build from [asymingt/qt_bazel_workspace](https://github.com/asymingt/qt_bazel_workspace) has been merged into this repository (see [Building Qt from source](#building-qt-from-source) above); `qt_bazel_workspace` remains an integration/CI workspace exercising all components and cross-compilation pairs.

## License

This work is published under Apache 2.0 License.

This work builds on top of [justbuchanan/bazel_rules_qt](https://github.com/justbuchanan/bazel_rules_qt) which is also licensed under Apache 2.0 and 
was forked from [bbreslauer/qt-bazel-example](https://github.com/bbreslauer/qt-bazel-example).
See [here](https://github.com/justbuchanan/bazel_rules_qt/graphs/contributors) for details.

## Thanks to all contributors ❤

 <a href = "https://github.com/Vertexwahn/rules_qt6/graphs/contributors">
   <img src = "https://contrib.rocks/image?repo=Vertexwahn/rules_qt6"/>
 </a>

This would not have been possible without all the effort from the contributors of this and the related projects.
Some initial work of the related projects dates back more than ten years by now.
