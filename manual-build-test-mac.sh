#!/bin/bash
# Manual parallel build on a dedicated test Mac, mirroring the GitHub Actions workflow
# (crossover-wine-build-test.yml) as of commit 5e18111, run directly via SSH
# instead of CI so we can compare timing/behavior side-by-side with the CI run.
set -x
exec > "$HOME/manual-build.log" 2>&1

echo "=== $(date) START ==="

echo "=== Set up x86_64 Homebrew (clone, no pre-installed /usr/local brew here) ==="
rm -rf "$HOME/homebrew-x86"
git clone --depth=1 https://github.com/Homebrew/brew "$HOME/homebrew-x86"
HOMEBREW_X86="$HOME/homebrew-x86"

echo "=== Install build deps (retry on lock race) ==="
ok=0
for attempt in 1 2 3; do
  if arch -x86_64 "$HOMEBREW_X86/bin/brew" install bison pkg-config freetype gettext libpng brotli; then
    ok=1
    break
  fi
  echo "brew install attempt $attempt failed, retrying..."
  rm -rf "$HOMEBREW_X86/var/homebrew/locks"
  sleep 10
done
[ "$ok" = "1" ] || { echo "BUILD FAILED: brew install"; exit 1; }

echo "=== Install llvm-mingw ==="
rm -rf "$HOME/llvm-mingw"
curl -L -o "$HOME/llvm-mingw.tar.xz" "https://github.com/mstorsjo/llvm-mingw/releases/download/20261202/llvm-mingw-20261202-ucrt-macos-universal.tar.xz"
mkdir -p "$HOME/llvm-mingw"
tar -xJf "$HOME/llvm-mingw.tar.xz" -C "$HOME/llvm-mingw" --strip-components=1

echo "=== Download CrossOver GPL source tarball ==="
rm -rf "$HOME/manual-build" && mkdir -p "$HOME/manual-build"
cd "$HOME/manual-build"
curl -L -o crossover-sources.tar.gz "https://media.codeweavers.com/pub/crossover/source/crossover-sources-26.3.0.tar.gz"
tar -xzf crossover-sources.tar.gz sources/wine

echo "=== Patch vulkan.c ==="
{ echo '#define SONAME_LIBVULKAN "libMoltenVK.dylib"'; cat sources/wine/dlls/win32u/vulkan.c; } > /tmp/vulkan.c.patched
mv /tmp/vulkan.c.patched sources/wine/dlls/win32u/vulkan.c

echo "=== Configure ==="
cd "$HOME/manual-build/sources/wine"
export PATH="$HOME/llvm-mingw/bin:$HOMEBREW_X86/opt/bison/bin:$HOMEBREW_X86/bin:$PATH"
SDKROOT=$(xcrun --sdk macosx --show-sdk-path)
CLANG_RT=$(find /Library/Developer/CommandLineTools/usr/lib/clang "$(xcode-select -p)/Toolchains/XcodeDefault.xctoolchain/usr/lib/clang" -name 'libclang_rt.osx.a' 2>/dev/null | head -1)
export CC="arch -x86_64 clang -arch x86_64 -isysroot $SDKROOT -mmacosx-version-min=10.15"
export CXX="arch -x86_64 clang++ -arch x86_64 -isysroot $SDKROOT -mmacosx-version-min=10.15"
export LDFLAGS="-Wl,-force_load,$CLANG_RT"
set -o pipefail
arch -x86_64 ./configure --disable-tests --enable-archs=i386,x86_64 || { echo "BUILD FAILED: configure"; exit 1; }

echo "=== Build ==="
arch -x86_64 make -j$(sysctl -n hw.ncpu) || { echo "BUILD FAILED: make"; exit 1; }

echo "=== make install-lib ==="
cd "$HOME/manual-build"
rm -rf "$HOME/wine-install-manual"
mkdir -p "$HOME/wine-install-manual"
arch -x86_64 make -C sources/wine install-lib DESTDIR="$HOME/wine-install-manual" || { echo "BUILD FAILED: install-lib"; exit 1; }

echo "=== Bundle freetype + deps ==="
EXTRALIBS="$HOME/wine-install-manual/usr/local/extralibs"
mkdir -p "$EXTRALIBS"
cp "$HOMEBREW_X86/opt/freetype/lib/libfreetype.6.dylib" \
   "$HOMEBREW_X86/opt/libpng/lib/libpng16.16.dylib" \
   "$HOMEBREW_X86/opt/brotli/lib/libbrotlidec.1.dylib" \
   "$HOMEBREW_X86/lib/libbrotlicommon.1.dylib" \
   "$EXTRALIBS/"
cd "$EXTRALIBS"
chmod u+w *.dylib
for f in *.dylib; do install_name_tool -id "@loader_path/$f" "$f"; done
install_name_tool -change "$HOMEBREW_X86/opt/libpng/lib/libpng16.16.dylib" @loader_path/libpng16.16.dylib libfreetype.6.dylib
install_name_tool -change "$HOMEBREW_X86/opt/brotli/lib/libbrotlidec.1.dylib" @loader_path/libbrotlidec.1.dylib libfreetype.6.dylib
install_name_tool -change @rpath/libbrotlicommon.1.dylib @loader_path/libbrotlicommon.1.dylib libbrotlidec.1.dylib
codesign --force -s - *.dylib

echo "=== Assemble app bundle ==="
APP="$HOME/TypingMaster-manual.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources/wine"
cp -R "$HOME/wine-install-manual/usr/local/bin" "$HOME/wine-install-manual/usr/local/lib" "$HOME/wine-install-manual/usr/local/share" "$HOME/wine-install-manual/usr/local/extralibs" "$APP/Contents/Resources/wine/"
chmod +x "$APP/Contents/MacOS/TypingMaster" 2>/dev/null

echo "=== Smoke test ==="
arch -x86_64 -e DYLD_FALLBACK_LIBRARY_PATH="$APP/Contents/Resources/wine/extralibs" \
  "$APP/Contents/Resources/wine/bin/wine" --version

echo "=== $(date) DONE ==="
