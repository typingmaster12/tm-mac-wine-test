Open-source software used in TypingMaster for macOS (Beta)
============================================================

This app runs the Windows version of TypingMaster using Wine, a compatibility
layer that lets Windows programs run on macOS. Wine and a few of its
dependencies are open source and are included below with their licenses.

Wine
----
License: GNU Lesser General Public License v2.1 (see WINE_LICENSE.txt)
This build is compiled from CodeWeavers' publicly published CrossOver source
tarball (the upstream Wine project plus CodeWeavers' own patches), built
unmodified except for standard build-configuration flags (enabling i386+x86_64
WOW64 support, so 32-bit Windows programs run correctly). No changes were made
to Wine's own source code.
Uses CrossOver Wine sources by CodeWeavers, available from
https://www.codeweavers.com/crossover/source
Corresponding source: https://media.codeweavers.com/pub/crossover/source/
The exact build steps used are public in this project's own build script:
https://github.com/typingmaster12/tm-mac-wine-test

FreeType
--------
License: The FreeType Project License (FTL) (see FREETYPE_LICENSE.txt)
Used by Wine for on-screen text rendering.

libpng
------
License: PNG Reference Library License (see LIBPNG_LICENSE.txt)
A dependency of FreeType.

Brotli (libbrotlidec / libbrotlicommon)
----------------------------------------
License: MIT License (see BROTLI_LICENSE.txt)
A dependency of FreeType.
