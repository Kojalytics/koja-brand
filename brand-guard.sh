#!/usr/bin/env bash
# Branding guard: fails (exit 1) when anything a customer can see still shows ArtCraft, a Craft app
# name, Discord, ArtCraft's links or developer ID, or when the Kojalytics license check is missing.
# Run it in a repo before every release:  bash brand-guard.sh <repo-dir> <app-id>
# Allowed: the attribution the license requires (copyright lines, "Based on <X>Craft by the
# ArtCraft team"), crate/dependency names and tests.
set -uo pipefail
REPO="${1:?usage: brand-guard.sh <repo-dir> <app-id>}"
ID="${2:?usage: brand-guard.sh <repo-dir> <app-id>}"
HERE="$(cd "$(dirname "$0")" && pwd)"
cd "$REPO" || exit 2
FAIL=0
bad() { printf '  ✗ %s\n' "$*"; FAIL=1; }

# Visible text: string literals in Rust code (not tests), installer files, translation catalogs.
# MailCraft's names (Koja Mail): UCS Labs, its site and bundle id; "the MailCraft contributors" are its copyright holders.
UCS='UCS Labs|UCS Care|mailcraft\.work|billsecond'
# Named as on kojalytics.com (KOJA_NAMES): the earlier names (WordKoja) count as leftovers too, except
# where they name files and folders (visible_rename.pl keeps those).
OLDKOJA=""
[ -n "${KOJA_NAMES:-}" ] && OLDKOJA="(?<![/\\\\])\\b(Photo|Vector|Film|Light|Pdf|Effect|Design|Word|Deck|Grid|CAD|Sound|Fig)Koja\\b(?!/|\\\\(?!b0\\b)|\\.(?:app|exe|icns|AppDir)\\b|\\.[A-Z])|"
PATTERN="${OLDKOJA}ArtCraft|getartcraft|storytold|ai\\.storyteller|\\b(Photo|Vector|Film|Light|Pdf|Effect|Design|Word|Deck|Grid|CAD|Sound|Fig)Craft\\b|(?:\\b|(?<=\\\\n))MailCraft\\b(?! contributors| authors)|Craft App Suite|[Dd]iscord|DJ6XS33FX8|$UCS"
ALLOW='Copyright|[A-Za-z]+Koja\.[A-Z]|registeredAppMachine=|RegisteredApplications" Name=|©|Based on|Basiert auf|MailCraft contributors|MailCraft authors|X-MailCraft-|b"MailCraft|MailCraft index\\n|ArtCraft Team and|by the ArtCraft team|from the ArtCraft team|the ArtCraft team|not affiliated with|git = "https://github.com/storytold|github\.com/storytold/craft-fonts'
# brand/patches/<id>.keep: texts that name a file or folder and keep the one-word name (visible_rename.pl).
if [ -n "${KOJA_NAMES:-}" ] && [ -f "$HERE/patches/$ID.keep" ]; then
  KEEP=$(perl -ne 'chomp; next if /^\s*(?:#|$)/; (my $r = quotemeta) =~ s/(\w+)Koja/$1(?:Craft|Koja)/g; push @r, $r; END { print join "|", @r }' "$HERE/patches/$ID.keep")
  [ -z "$KEEP" ] || ALLOW="$ALLOW|$KEEP"
fi
RS=$(git ls-files 'crates/*.rs' 'apps/*.rs' | grep -vE '(^|/)tests?(/|\.rs$)|_tests?\.rs$|/tests_[a-z0-9_]+\.rs$|/benches/|/examples/|^crates/mcp/|-cli/|/i18n(\.rs|/)')
if [ -n "${KOJA_NAMES:-}" ]; then
# Whole files, cut the way visible_rename.pl cuts them: comments, byte strings and char literals are
# passed over, and a text may span lines ("…\<newline>…", r#"…"#). Test modules at the end of a file
# (#[cfg(test)]) and folder names (.join("WordKoja")) don't count.
HITS=$(printf '%s\n' "$RS" | tr '\n' '\0' | P="$PATTERN" A="$ALLOW" xargs -0 perl -0777 -ne '
  my $end = /^\s*#\[cfg\(test\)\]/m ? $-[0] : length;
  while (m{(?<keep>//[^\n]*|/\*.*?\*/|(?<![\w])b(?:r(?<h1>\#*)".*?"\k<h1>|"(?:[^"\\]|\\.)*"|\x27(?:[^\x27\\]|\\.)\x27)|\x27(?:[^\x27\\\n]|\\[^\n]{1,10}?)\x27)|(?<join>(?:\.join|\bstorage_dir|\bprefs_path_for)\(\s*)?(?<text>(?<![\w])r(?<h2>\#*)".*?"\k<h2>|"(?:[^"\\]|\\.)*")}gs) {
    last if $-[0] >= $end;
    next unless defined $+{text};
    # (Read before the matches below, which replace %+.)
    my ($s, $at, $join) = ($+{text}, $-[0], defined $+{join});
    next if $s =~ /^.discord.$/ || $s !~ /$ENV{P}/ || ($join && $s =~ /^"\w+Koja(?: [^"]*)?"$/);
    my $from = rindex($_, "\n", $at) + 1;
    my $to = index($_, "\n", $at); $to = length if $to < 0;
    next if $s =~ /$ENV{A}/ || substr($_, $from, $to - $from) =~ /$ENV{A}/;
    my $line = 1 + (substr($_, 0, $at) =~ tr/\n//);
    (my $one = $s) =~ s/\s*\n\s*/ /g;
    print "$ARGV:$line: $one\n";
  }')
else
HITS=$(printf '%s\n' "$RS" | tr '\n' '\0' | P="$PATTERN" A="$ALLOW" xargs -0 perl -ne '
  next if /^\s*\/\//;                       # comments
  $in_test = 1 if /^\s*#\[cfg\(test\)\]/;   # test modules at the end of a file
  next if $in_test;
  while (/("(?:[^"\\]|\\.)*")/g) { my $s = $1; next if $s =~ /^.discord.$/; print "$ARGV:$.: $s\n" if $s =~ /$ENV{P}/ && $_ !~ /$ENV{A}/; }
} continue { if (eof) { close ARGV; $in_test = 0 }')
fi
# Catalogs also hold unused entries (a removed Discord button's label), so only names and links count
# there; a label the code still uses shows up in the Rust check above.
NAMES="ArtCraft|getartcraft|storytold|ai\\.storyteller|\\b(Photo|Vector|Film|Light|Pdf|Effect|Design|Word|Deck|Grid|CAD|Sound|Fig|Mail)Craft\\b|Craft App Suite|Craft Apps\\)|$UCS"
FILES=$(git ls-files packaging 'crates/*' 'apps/*' | grep -E '^packaging/(macos|windows)/|/i18n/|/locales?/' \
  | grep -vE '\.(rs|png|tiff|icns|ico|ttf|otf|md)$|LICENSE|\.attribution$')
if [ -n "${KOJA_NAMES:-}" ]; then
# Line by line in perl, for the lookarounds of OLDKOJA: folder and file names (WordKoja.app,
# Software\WordKoja\…) keep the one-word name, and so do the bundle's executable and icon file (the
# line after their Info.plist key) and the Windows install folder, as visible_rename.pl keeps them.
OTHER=$(printf '%s\n' "$FILES" | grep . | tr '\n' '\0' | P="$OLDKOJA$NAMES" A="$ALLOW" xargs -0 perl -ne '
  my $file = $prev =~ /<key>CFBundle(?:Executable|IconFile)<\/key>\s*$/; $prev = $_;
  next if -B $ARGV || /^\s*(#|\/\/)/ || !/$ENV{P}/ || /$ENV{A}/;
  next if $file || /Id="INSTALLFOLDER"|<key>CFBundle(?:Executable|IconFile)<\/key>\s*<string>/;
  print "$ARGV:$.: $_";
} continue { if (eof) { close ARGV; $prev = "" }')
else
OTHER=$(printf '%s\n' "$FILES" | grep . | tr '\n' '\0' | xargs -0 grep -nIE "$NAMES" 2>/dev/null | grep -vE "$ALLOW" | grep -vE '^[^:]+:[0-9]+:\s*(#|//)')
fi
[ -z "$HITS$OTHER" ] || { bad "visible ArtCraft/Craft/Discord text:"; printf '%s\n' "$HITS" "$OTHER" | grep . | cut -c1-200 | head -40 | sed 's/^/      /'; }

# Windows: the installer and the exe name Kojalytics as publisher, not ArtCraft's company.
LM=$(git grep -n 'Learning Machines' -- packaging/windows 'apps/*/build.rs' 'crates/*/build.rs' 2>/dev/null)
[ -z "$LM" ] || { bad "Windows publisher still ArtCraft's company (run brand/windows_brand.py):"; printf '%s\n' "$LM" | cut -c1-200 | head -5 | sed 's/^/      /'; }

# The attribution must name the original, not claim Kojalytics wrote it.
CLAIM=$( { printf '%s\n' "$RS" | tr '\n' '\0' | xargs -0 grep -nE 'Based on [A-Za-z]+Koja|Based on Koja [A-Z]|by the Kojalytics [Tt]eam' 2>/dev/null
  git ls-files 'crates/*' 'apps/*' | grep -E '/i18n/|/locales?/' | tr '\n' '\0' | xargs -0 grep -nE 'Based on [A-Za-z]+Koja|Based on Koja [A-Z]|Basiert auf [A-Za-z]+Koja|Basiert auf Koja [A-Z]' 2>/dev/null; } | grep -vE '^[^:]+:[0-9]+:\s*//')
[ -z "$CLAIM" ] || { bad "attribution rewritten (must say 'Based on <X>Craft by the ArtCraft team'):"; printf '%s\n' "$CLAIM" | cut -c1-200 | head -5 | sed 's/^/      /'; }

# GitHub buttons and source links in the UI.
GH=$(printf '%s\n' "$RS" | grep -vE '/i18n(\.rs|/)|^crates/mcp/' | tr '\n' '\0' | xargs -0 grep -nE 'help\.github|links::GITHUB|"Source code|Source on GitHub|GitHub repository|tl!\("GitHub"\)' 2>/dev/null | grep -vE '^[^:]+:[0-9]+:\s*//')
[ -z "$GH" ] || { bad "GitHub buttons/links in the UI:"; printf '%s\n' "$GH" | cut -c1-200 | head -10 | sed 's/^/      /'; }

# ArtCraft's logo files.
LOGOS=$(git ls-files | grep -iE '(^|/)artcraft-(logo|mark)[^/]*\.(svg|png)$')
[ -z "$LOGOS" ] || bad "ArtCraft logo files: $LOGOS"
# The ArtCraft mark drawn from an outline in code (DesignKoja's About did that until 0.9.4).
OUTLINE=$(git grep -lF 'M104.28,49.49' 2>/dev/null)
[ -z "$OUTLINE" ] || bad "ArtCraft mark outline in: $OUTLINE"

# The Kojalytics license check (apps only, not the launcher).
if [ "$ID" != craft-launcher ]; then
  GATE=$(git grep -l 'license::gate(' -- "apps/$ID/src" 'crates/ui-egui/src' 2>/dev/null | head -1)
  [ -n "$GATE" ] || bad "license check (license::gate) missing in apps/$ID/src and crates/ui-egui/src"
  git grep -q 'kojalytics-device:' -- "apps/$ID/src" 'crates/ui-egui/src' 2>/dev/null || bad "Kojalytics license module missing"
else
  grep -q 'TEAM_ID: &str = "SF4KRG2343"' crates/native/src/install.rs || bad "launcher does not trust team SF4KRG2343"
fi

# The Kojalytics app icon (when brand/icons has one for this app).
ICON="$HERE/icons/$ID.svg"
if [ -f "$ICON" ] && [ -f "assets/app-icon/$ID.svg" ] && ! cmp -s "$ICON" "assets/app-icon/$ID.svg"; then
  bad "app icon is not the Kojalytics icon (run brand/icons/apply_icons.py)"
fi

# Bundle id and the NOTICE attribution.
PLIST=$(git ls-files 'packaging/macos/*' | xargs grep -lE 'CFBundleIdentifier' 2>/dev/null | head -1)
[ -z "$PLIST" ] || ! grep -q 'ai\.storyteller' "$PLIST" || bad "bundle id still ai.storyteller in $PLIST"
grep -q 'Kojalytics' NOTICE 2>/dev/null || bad "NOTICE has no Kojalytics attribution"

if [ "$FAIL" = 0 ]; then echo "✓ brand guard: $ID is clean"; else echo "✗ brand guard: $ID FAILED"; fi
exit "$FAIL"
