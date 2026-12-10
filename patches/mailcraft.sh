#!/usr/bin/env bash
# Koja Mail (MailCraft by UCS Labs): what the general rules don't cover. Run in the repo by
# rebrand.sh, after the visible rename. Every step is safe to run again.
set -euo pipefail

# UCS Labs' trademarks (their TRADEMARKS.md: a changed version deletes assets/trademarks/ and the
# code that shows it, and must not look made or endorsed by UCS Labs). About says who publishes it.
git rm -q -r --ignore-unmatch assets/trademarks
rm -rf assets/trademarks
D=crates/ui-egui/src/dialogs.rs
perl -0pi -e 's{\n///[^\n]*UCS Labs monogram.*?\nfn labs_mark\(.*?\n\}\n}{\n}s' "$D"
perl -0pi -e 's{ui\.horizontal\(\|ui\| \{\n\s*if let Some\(mark\) = labs_mark\([^\n]*\n[^\n]*\n\s*\}\n(\s*)ui\.label\(egui::RichText::new\(tl!\("Made by UCS Labs"\)\)\.color\(t\.text_dim\)\);\n\s*\}\);}{ui.label(egui::RichText::new(tl!("Published by Kojalytics. Based on MailCraft.")).color(t.text_dim));}s' "$D"
perl -ni -e 'print unless /tl!\("The UCS Labs name and logo are trademarks of UCS Care Group Limited; see TRADEMARKS\.md\."\)/' "$D"
# The Contributors tab links to the upstream project on GitHub: Koja apps link only to kojalytics.com.
perl -pi -e 's{^(pub\(crate\) const CONTRIBUTORS_LINK: &str = )"[^"]*";}{$1"https://www.kojalytics.com/koja-apps";}' crates/ui-egui/src/backstage.rs

# The bundle id is com.kojalytics.mailcraft everywhere: file names too (the icons the code includes).
{ git ls-files | grep 'io\.github\.billsecond\.mailcraft' || true; } | while IFS= read -r f; do
  git mv -f "$f" "${f//io.github.billsecond.mailcraft/com.kojalytics.mailcraft}"
done
{ git grep -lI 'io\.github\.billsecond\.mailcraft' || true; } | tr '\n' '\0' | xargs -0 -r perl -pi -e 's/\bio\.github\.billsecond\.mailcraft\b/com.kojalytics.mailcraft/g'

# GitHub: only Kojalytics' workflows run here, and nothing asks UCS Labs' maintainers, sponsors or
# testers (their CODEOWNERS, funding link, issue forms, Dependabot).
for w in $(git ls-files .github/workflows); do
  case "$(basename "$w")" in koja-sync.yml | kojalytics-*.yml) ;; *) git rm -q -- "$w" ;; esac
done
git rm -q -r --ignore-unmatch .github/FUNDING.yml .github/dependabot.yml .github/CODEOWNERS .github/ISSUE_TEMPLATE \
  .github/tester-welcome.md .github/pull_request_template.md .github/codeql .github/scripts

# The source the build names (Search Commands › Report a Problem, the crates' metadata): Kojalytics' copy.
perl -pi -e 's{^repository = "https://github\.com/(?:UCS-Care-Group|UCSLabs)/mailcraft"}{repository = "https://github.com/Kojalytics/mailcraft"}' Cargo.toml

# Updates come from the Kojalytics Launcher: the app neither asks GitHub nor updates itself.
M=apps/mailcraft/src/main.rs
perl -0pi -e 's{update_check: Some\(Box::new\(move \|pre_releases\| \{\n.*?\n\s*\}\)\),}{update_check: None,}s' "$M"
perl -0pi -e 's{update_download: updates\.map\(\|updates\| update_download\(&download_ctx, updates\.clone\(\)\)\),}{update_download: None,}' "$M"

# Help, Get Support, Feedback and What's New open kojalytics.com; no Report a Problem button (it
# files GitHub issues).
H=crates/engine/src/cmd/help.rs
perl -pi -e 's{^/// The project.s repository, as the build names it.*}{/// Kojalytics\x27 site: Koja Mail\x27s help, support and news.}; s{^pub const REPOSITORY: &str = env!\("CARGO_PKG_REPOSITORY"\);}{pub const REPOSITORY: &str = "https://www.kojalytics.com";}' "$H"
perl -pi -e 's{page\("#readme"\)}{page("koja-apps")}; s{page\("tree/main/docs"\)}{page("koja-apps")}; s{page\("issues"\)}{page("support")}; s{\{"url": page\("issues/new/choose"\), "dialog": "reportProblem"\}}{{"url": page("contact")}}; s{page\(&format!\("releases/tag/v\{VERSION\}"\)\)}{page("koja-apps")}' "$H"
perl -0pi -e 's{    assert!\(repo\.starts_with\("https://github\.com/"\), "\{repo\}"\);\n.*?    assert_eq!\(feedback\["dialog"\], "reportProblem"\);\n}{    assert_eq!(repo, "https://www.kojalytics.com");\n    assert_eq!(url(&mut s, "help.help"), format!("{repo}/koja-apps"));\n    assert_eq!(url(&mut s, "help.support"), format!("{repo}/support"));\n    assert_eq!(url(&mut s, "help.training"), format!("{repo}/koja-apps"));\n    assert_eq!(url(&mut s, "help.whatsNew"), format!("{repo}/koja-apps"));\n    assert_eq!(url(&mut s, "help.feedback"), format!("{repo}/contact"));\n}s' crates/engine/src/cmd/help_tests.rs
S=crates/ui-egui/src/send_receive.rs
perl -0pi -e 's{        "help\.feedback" => \{\n            let _ = app\.run\("ui\.reportProblem", json!\(\{\}\)\);\n        \}\n        "help\.help" \| "help\.training" \| "help\.support" \| "help\.whatsNew" => \{}{        "help.help" | "help.training" | "help.support" | "help.feedback" | "help.whatsNew" => \{}; s{, and Feedback opens Report a Problem\.}{, Feedback too.}' "$S"
perl -0pi -e 's{    let news = a\.run\("help\.whatsNew", json!\(\{\}\)\)\.unwrap\(\);\n.*?"Report a Problem says what goes before anything does"\);\n}{    let feedback = a.run("help.feedback", json!({})).unwrap();\n    assert!(feedback["url"].as_str().unwrap().starts_with(mailcraft_engine::cmd::help::REPOSITORY));\n    assert!(a.dialog.is_none(), "Feedback is a page of kojalytics.com");\n}s' crates/ui-egui/src/send_receive_tests.rs
perl -ni -e 'print unless /Item::big\("report", "Report a\\nProblem", "ui\.reportProblem"/' crates/ui-egui/src/ribbon.rs
C=crates/ui-egui/src/chrome.rs
perl -0pi -e 's{\n/// "Report a Problem", beside Copy Diagnostics.*?\nfn report_pill\(.*?\n\}\n}{\n}s; s{\n\s*ui\.add_space\(4\.0\);\n\s*report_pill\([^\n]*\n}{\n}s' "$C"

# No problem reports to UCS Labs' server. Microsoft sign-in only with Kojalytics' own registration
# (KOJA_MS_CLIENT_ID; empty: Outlook.com and Microsoft 365 aren't offered, IMAP accounts are).
perl -pi -e 's{^MAILCRAFT_REPORT_URL = .*}{MAILCRAFT_REPORT_URL = ""}' .cargo/config.toml
KOJA_MS_CLIENT_ID="${KOJA_MS_CLIENT_ID:-}" perl -pi -e 's{^MAILCRAFT_MS_CLIENT_ID = .*}{MAILCRAFT_MS_CLIENT_ID = "$ENV{KOJA_MS_CLIENT_ID}"}' .cargo/config.toml

# Windows: Kojalytics as publisher of the installer and the exe, links to kojalytics.com.
W=packaging/windows/mailcraft.wxs
perl -pi -e 's{Manufacturer="[^"]*"}{Manufacturer="Kojalytics"}g; s{(Id="ARP(?:URLINFOABOUT|URLUPDATEINFO|HELPLINK)" Value=)"[^"]*"}{$1"https://www.kojalytics.com/koja-apps"}g' "$W"
perl -pi -e 's{\.set\("CompanyName", "[^"]*"\)}{.set("CompanyName", "Kojalytics")}; s{\.set\("FileDescription", "Koja Mail mail and calendar"\)}{.set("FileDescription", "Koja Mail")}' apps/mailcraft/build.rs

# NOTICE: Kojalytics' changes, the original's copyright and attribution kept.
if head -1 NOTICE | grep -qx MailCraft; then
  perl -0pi -e 's{\AMailCraft\n}{Koja Mail\nCopyright (c) 2026 Kojalytics (modifications).\nBased on MailCraft by the MailCraft contributors (UCS Labs):\n\n}' NOTICE
  cat >>NOTICE <<'EOF'

Changes by Kojalytics: renamed the app to Koja Mail, removed the UCS Labs name and marks, turned off
the update check and problem reports to UCS Labs' servers (updates come from the Kojalytics
Launcher), pointed links at kojalytics.com and added the Kojalytics license check. Kojalytics is not
affiliated with, sponsored or endorsed by UCS Labs or UCS Care Group Limited. The Kojalytics name and
logo are trademarks of Kojalytics and are not covered by the license above.
EOF
fi

# The Android app isn't shipped, but its texts are in the same catalogues: rename them alike.
BRAND="${BRAND:-$(cd "$(dirname "$0")/.." && pwd)}"
git ls-files 'apps/mailcraft-android/*.kt' | tr '\n' '\0' | { xargs -0 grep -l --null 'MailCraft' || true; } | KOJA_CODE=1 xargs -0 -r perl -pi "$BRAND/visible_rename.pl"

# Attachment previews use Koja PDF's and Koja Photo's helpers, found by folder: Program Files\PdfKoja
# and PdfKoja.app keep the one-word names (visible_rename.pl), written in two parts so the rename
# leaves them be.
perl -pi -e 's{(executable\("MAILCRAFT_(PDF|PHOTO)CRAFT_CLI", )"[^"]*"}{$1 . ($2 eq "PDF" ? q{concat!("Pdf", "Koja")} : q{concat!("Photo", "Koja")})}e' apps/mailcraft/src/attachment_render.rs

# MailCraft's tests check the texts, folders and names the code uses: they get the code's rename
# (string literals only; mail headers and file formats keep their names in both). Only where the code
# is renamed (crates, apps); the spelling tests use the name as a word, not as text on screen.
git ls-files 'crates/*.rs' 'apps/*.rs' | grep -E '/tests/|tests\.rs$|_tests\.rs$' | grep -v '^crates/spell/' | tr '\n' '\0' \
  | { xargs -0 grep -lE --null 'MailCraft|ArtCraft|(Pdf|Photo)Craft|mailcraft\.work|billsecond|UCSLabs|UCS-Care-Group' || true; } \
  | KOJA_CODE=1 xargs -0 -r perl -pi "$BRAND/visible_rename.pl"
# The MSI installs into Program Files\Koja Mail (any case).
perl -pi -e 's{c:\\program files\\mailcraft\\}{c:\\program files\\koja mail\\}g' apps/mailcraft/src/install_tests.rs
# About › Contributors links to kojalytics.com (above).
perl -pi -e 's{"github\.com/(?:UCS-Care-Group|UCSLabs|Kojalytics)/mailcraft/graphs/contributors"}{"www.kojalytics.com/koja-apps"}' crates/ui-egui/src/tests.rs
# Tests of what Koja Mail doesn't have don't run: the Report a Problem button (removed above), the
# app's own update check on GitHub (the Kojalytics Launcher updates it) and UCS Labs' workflows
# (Kojalytics' are others).
ignore() { # <file> <reason> [<a test's body contains this regex>]: #[ignore] those tests
  F="$1" R="$2" B="${3:-}" perl -0pi -e '
    my ($r, $b) = ($ENV{R}, $ENV{B});
    s{^([ \t]*)#\[test\]\n(\1fn \w+\(\)[^\n]*\{\n(?:(?!^\1\}\n).)*?^\1\}\n)}{
      my ($in, $fn) = ($1, $2);
      ($b eq "" || $fn =~ /$b/) ? "$in#[test]\n$in#[ignore = \"$r\"]\n$fn" : "$in#[test]\n$fn"
    }gmse' "$1"
}
ignore crates/ui-egui/src/report_problem/tests.rs "Koja Mail has no Report a Problem button" 'get_by_label\("Report a Problem"\)|open_window\('
ignore crates/net/src/update.rs "Koja Mail is updated by the Kojalytics Launcher, not from GitHub"
perl -0pi -e 's{(#\[test\]\n)(fn (?:the_repositorys_workflows_pass|only_ci_on_main_gives_ci_ok)\(\))}{$1#[ignore = "Kojalytics\x27 workflows are not UCS Labs\x27"]\n$2}g' xtask/src/workflows_tests.rs

# The translation catalogues follow the code (texts gone, the publisher line new), in German too.
perl -pi -e 's{Project-Id-Version: MailCraft}{Project-Id-Version: Koja Mail}' xtask/src/i18n.rs
cargo run -q -p xtask -- i18n >/dev/null
perl -0pi -e 's{(msgid "Published by Kojalytics\. Based on MailCraft\."\n)msgstr ""}{${1}msgstr "Herausgegeben von Kojalytics. Basiert auf MailCraft."}' crates/i18n/po/de.po

# What must hold afterwards (brand-guard.sh checks the visible text).
! grep -q 'labs_mark' "$D" || { echo "error: UCS Labs mark still in $D" >&2; exit 1; }
! grep -q 'report_pill' "$C" || { echo "error: Report a Problem still in $C" >&2; exit 1; }
grep -q '^pub const REPOSITORY: &str = "https://www.kojalytics.com";' "$H" || { echo "error: Help still points at GitHub" >&2; exit 1; }
! grep -q 'update_check: Some(' "$M" || { echo "error: update check still on in $M" >&2; exit 1; }
grep -q '^MAILCRAFT_REPORT_URL = ""' .cargo/config.toml || { echo "error: report URL still set" >&2; exit 1; }
echo "Koja Mail: UCS Labs marks removed, update check and reports off, Kojalytics as Windows publisher"
