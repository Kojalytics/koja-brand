#!/usr/bin/env bash
# Koja RAW (LightKoja): the default library keeps its folder. A library made while the app was named
# LightKoja is ~/Pictures/LightKoja Library and stays the default; only a new one is named after Koja RAW
# (library::DEFAULT_NAME).
set -euo pipefail
F=crates/engine/src/library.rs
if ! grep -q 'join("LightKoja Library")' "$F"; then
  perl -0pi -e 's{\n([ \t]*)Some\(PathBuf::from\(home\)\.join\("Pictures"\)\.join\(DEFAULT_NAME\)\)\n}{\n$1let pictures = PathBuf::from(home).join("Pictures");\n$1// A library made while the app was named LightKoja keeps its folder.\n$1let earlier = pictures.join("LightKoja Library");\n$1Some(if earlier.is_dir() { earlier } else { pictures.join(DEFAULT_NAME) })\n}' "$F"
  grep -q 'join("LightKoja Library")' "$F" || { echo "error: patches/lightcraft.sh: library::default_dir() in $F changed; keep ~/Pictures/LightKoja Library by hand" >&2; exit 1; }
fi
