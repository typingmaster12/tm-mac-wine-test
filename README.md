# TypingMaster for Mac — Wine build & packaging

This repository builds and packages the macOS beta of [TypingMaster](https://www.typingmaster.com/), which runs the Windows version of TypingMaster on macOS through [Wine](https://www.winehq.org/), a Windows-compatibility layer.

## What's in this repo

- `.github/workflows/crossover-wine-build-test.yml` — a GitHub Actions workflow that compiles Wine (x86_64) from the source code [CodeWeavers](https://www.codeweavers.com/) publishes for its [CrossOver](https://www.codeweavers.com/crossover) product, then assembles it into a `TypingMaster.app` bundle alongside the TypingMaster program.
- `app-resources/` — our own launcher script, app icon, license texts, and the TypingMaster program files bundled inside the app.
- `make-release-dmg.sh`, `make-dmg-background.swift` — scripts that build the distributable `.dmg` installer.

## License

**Wine and its dependencies are open source; TypingMaster itself is proprietary.**

- **Wine**, as published by CodeWeavers in the CrossOver source, is distributed under the [GNU Lesser General Public License v2.1](https://www.gnu.org/licenses/old-licenses/lgpl-2.1.html). The only modification this repo makes to Wine's own source is a one-line build-time patch in the CI workflow (defining `SONAME_LIBVULKAN` in `dlls/win32u/vulkan.c`); the rest of this repo is build/packaging tooling around an unmodified Wine build. Uses CrossOver Wine sources by CodeWeavers, available from [https://www.codeweavers.com/crossover/source](https://www.codeweavers.com/crossover/source).
- **FreeType** — [The FreeType Project License](https://freetype.org/license.html)
- **libpng** — [PNG Reference Library License](https://www.libpng.org/pub/png/src/libpng-LICENSE.txt)
- **Brotli** — [MIT License](https://github.com/google/brotli/blob/master/LICENSE)

Full license texts and copyright notices for all of the above are in [`app-resources/Licenses/`](app-resources/Licenses/) and are copied into every built `TypingMaster.app` at `Contents/Resources/Licenses/`.

**TypingMaster itself** (the Windows program files under `app-resources/typingmaster/`, including `TypingMaster.exe`) is proprietary software, © Cloud Kayak Labs, Inc. All rights reserved. It is included here only as a build input for packaging; no rights to it are granted by this repository's license status for the build tooling. See [`app-resources/typingmaster/COPYRIGHT.txt`](app-resources/typingmaster/COPYRIGHT.txt) for the full notice.

The build scripts, workflow, launcher, and packaging code we wrote ourselves in this repo (everything other than Wine itself and the TypingMaster program files) are provided as-is for transparency into how this beta is built; please contact us before reusing them for another product.
