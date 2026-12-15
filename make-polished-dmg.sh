#!/bin/bash
set -e
rm -f ~/TypingMaster-Mac-Beta-polished.dmg
rm -f ~/rw.*.TypingMaster-Mac-Beta-polished.dmg
cd ~
export PATH="/opt/homebrew/bin:$PATH"
create-dmg \
  --volname "TypingMaster" \
  --background "/tmp/dmg-bg-raw.png" \
  --window-pos 200 120 \
  --window-size 600 400 \
  --icon-size 100 \
  --icon "TypingMaster.app" 150 200 \
  --hide-extension "TypingMaster.app" \
  --app-drop-link 450 200 \
  --no-internet-enable \
  "TypingMaster-Mac-Beta-polished.dmg" \
  "TypingMaster.app"
echo
echo "=== DONE ==="
ls -la ~/TypingMaster-Mac-Beta-polished.dmg
