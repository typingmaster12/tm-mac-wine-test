#!/bin/bash
APP_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
WINE_DIR="$APP_DIR/Contents/Resources/wine"
WINEPREFIX="$HOME/Library/Application Support/TypingMaster/wineprefix"
INSTALL_DIR="$WINEPREFIX/drive_c/Program Files/TypingMaster"
FIRST_RUN=0
if [ ! -d "$WINEPREFIX" ]; then
    FIRST_RUN=1
fi
mkdir -p "$WINEPREFIX"
export WINEPREFIX

# Run from a writable copy inside the Wine prefix, never in place inside the
# app bundle: the bundle must stay untouched for code signing/notarization
# to keep validating it at launch, and a copy here is always writable and
# private per macOS user account regardless of how /Applications got set up.
if [ ! -f "$INSTALL_DIR/TypingMaster.exe" ]; then
    mkdir -p "$INSTALL_DIR"
    cp -R "$APP_DIR/Contents/Resources/typingmaster/." "$INSTALL_DIR/"
fi
export WINEDLLOVERRIDES="mscoree,mshtml=d"
WINE_BIN="arch -x86_64 -e DYLD_FALLBACK_LIBRARY_PATH=$WINE_DIR/extralibs $WINE_DIR/bin/wine"

DIALOG_PID=""
if [ "$FIRST_RUN" = "1" ]; then
    # No "giving up after" timeout: the actual wineboot/prefix bootstrap can
    # take several minutes on first run, and a fixed timeout shorter than
    # that let the dialog silently vanish mid-wait with no feedback. We
    # explicitly kill this process ourselves once setup is actually done.
    osascript -e 'display dialog "Setting up TypingMaster for first use. This may take a few minutes…" buttons {"OK"} default button 1 with icon note' >/dev/null 2>&1 &
    DIALOG_PID=$!

    $WINE_BIN reg add 'HKCU\Control Panel\Desktop' /v LogPixels /t REG_DWORD /d 120 /f >/dev/null 2>&1

    # Substitute only the fonts the app uses that don't exist on macOS, so
    # they render via a real native font file instead of falling back to a
    # bundled Windows TTF rasterized by FreeType, which looks noticeably
    # rougher. Verdana, Arial, Arial Black, Tahoma, Courier New, Times New
    # Roman, Georgia, and Symbol are genuine macOS system fonts already
    # (Apple ships the real Microsoft-licensed TTFs), so those are left
    # alone on purpose.
    $WINE_BIN reg add 'HKCU\Software\Wine\Fonts\Replacements' /v "Segoe UI" /t REG_SZ /d "Helvetica Neue" /f >/dev/null 2>&1
    $WINE_BIN reg add 'HKCU\Software\Wine\Fonts\Replacements' /v "Segoe UI Semibold" /t REG_SZ /d "Helvetica Neue Bold" /f >/dev/null 2>&1
    $WINE_BIN reg add 'HKCU\Software\Wine\Fonts\Replacements' /v "MS Sans Serif" /t REG_SZ /d "Helvetica Neue" /f >/dev/null 2>&1
    $WINE_BIN reg add 'HKCU\Software\Wine\Fonts\Replacements' /v "System" /t REG_SZ /d "Helvetica Neue" /f >/dev/null 2>&1
    $WINE_BIN reg add 'HKCU\Software\Wine\Fonts\Replacements' /v "Nirmala UI" /t REG_SZ /d "Kohinoor" /f >/dev/null 2>&1
    $WINE_BIN reg add 'HKCU\Software\Wine\Fonts\Replacements' /v "Small Fonts" /t REG_SZ /d "Lucida Grande" /f >/dev/null 2>&1

    COMPUTERNAME=$($WINE_BIN cmd /c echo %COMPUTERNAME% 2>/dev/null | tr -d '\r\n')
    if [ -n "$COMPUTERNAME" ]; then
        APPDATA_DIR="$WINEPREFIX/drive_c/users/$(whoami)/AppData/Roaming/TypingMaster11"
        [ -d "$APPDATA_DIR" ] || APPDATA_DIR="$WINEPREFIX/drive_c/users/crossover/AppData/Roaming/TypingMaster11"
        mkdir -p "$APPDATA_DIR"
        WKS_FILE="$APPDATA_DIR/${COMPUTERNAME}.wk10"
        if [ ! -f "$WKS_FILE" ]; then
            echo "DpiAlertIsShown=1" > "$WKS_FILE"
        fi
    fi

    if [ -n "$DIALOG_PID" ]; then
        kill "$DIALOG_PID" 2>/dev/null
    fi
fi

cd "$INSTALL_DIR"
exec $WINE_BIN TypingMaster.exe
