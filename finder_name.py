#!/usr/bin/env python3
"""Usage: finder_name.py <packaging/macos/package.sh>

An app named as on kojalytics.com keeps its bundle file name (WordKoja.app), or updates and other apps
would no longer find it. Finder, the Dock and Launchpad show "Koja Write" through a localized display
name, which macOS uses only when CFBundleDisplayName equals the file name. Adds that to package.sh,
right after it writes Info.plist; run again, it changes nothing.
"""
import sys
from pathlib import Path

ANCHOR = '"$HERE/Info.plist.in" >"$APP/Contents/Info.plist"\n'
STEP = r'''# Finder, the Dock and Launchpad show the app's name; the bundle keeps its one-word file name.
SHOWN="$(plutil -extract CFBundleDisplayName raw -o - "$APP/Contents/Info.plist")"
FILE_NAME="$(basename "$APP" .app)"
if [ "$SHOWN" != "$FILE_NAME" ]; then
  plutil -replace CFBundleDisplayName -string "$FILE_NAME" "$APP/Contents/Info.plist"
  plutil -replace LSHasLocalizedDisplayName -bool true "$APP/Contents/Info.plist"
  for l in en de es fr it nl pt pt-BR pl cs hu tr ru ja ko zh-Hans zh-Hant; do
    mkdir -p "$APP/Contents/Resources/$l.lproj"
    printf '"CFBundleDisplayName" = "%s";\n"CFBundleName" = "%s";\n' "$SHOWN" "$SHOWN" \
      >"$APP/Contents/Resources/$l.lproj/InfoPlist.strings"
  done
fi
'''

path = Path(sys.argv[1])
text = path.read_text(encoding="utf-8")
if "LSHasLocalizedDisplayName" in text:
    print("package.sh: Finder name already set")
    sys.exit()
if text.count(ANCHOR) != 1:
    sys.exit(f"error: finder_name.py: {path} no longer writes Info.plist from Info.plist.in in one place")
path.write_text(text.replace(ANCHOR, ANCHOR + STEP), encoding="utf-8")
print("package.sh: Finder, Dock and Launchpad show the app's name")
