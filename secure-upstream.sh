#!/usr/bin/env bash
# Keeps Kojalytics' own copies of the ArtCraft and UCS Labs code the Koja apps are built from, so the
# apps can still be built if ArtCraft (github.com/storytold) or UCS Labs (github.com/UCSLabs) take
# their repositories down:
#
#   brand/secure-upstream.sh        (gh signed in as Kojalytics)
#
# It runs twice a month, on the 8th and the 22nd, in GitHub Actions (.github/workflows/secure-upstream.yml,
# with the token KOJA_UPSTREAM_TOKEN), so the copies follow every update from ArtCraft on their own.
#
# At build time the apps fetch storytold/craft-libs (all 13), winprint.rs (PdfKoja, PhotoKoja),
# indd-utils (DesignKoja), parts of pdfcraft (DesignKoja) and filmcraft (EffectKoja), and LightKoja
# the fonts of storytold/craft-fonts; Koja Mail fetches UCSLabs/winit. The copies live in Kojalytics/<repo>:
# 1. forks of craft-libs, winprint.rs, indd-utils, craft-fonts and winit: their main follows the original's
# 2. Kojalytics/pdfcraft and Kojalytics/filmcraft: branch upstream-main follows ArtCraft's main
# 3. a commit an app pins (Cargo.lock on main and koja-sync, LightKoja's font revision) that none of
#    these branches contains gets a branch pin-<sha7> of its own
# Exit 0 = every pinned commit is in a Kojalytics copy, 1 = at least one is not (see the output).
#
# The app workflows (kojalytics-release.yml, kojalytics-windows.yml, koja-sync.yml) switch to the
# copies on their own: an ArtCraft or UCS Labs repository the build needs that does not answer is
# fetched from Kojalytics/<repo> instead (Actions › Kojalytics release (Windows) › Run workflow with
# force_kojalytics_copies tests that). To build on a computer while ArtCraft is gone:
#   git config --global url."https://github.com/Kojalytics/".insteadOf "https://github.com/storytold/"
#   git config --global url."https://github.com/Kojalytics/winit".insteadOf "https://github.com/UCSLabs/winit"
#   export CARGO_NET_GIT_FETCH_WITH_CLI=true
set -uo pipefail
FORKS="storytold/craft-libs storytold/winprint.rs storytold/indd-utils storytold/craft-fonts UCSLabs/winit"
APP_COPIES="pdfcraft filmcraft"
APPS="wordcraft gridcraft deckcraft pdfcraft photocraft filmcraft soundcraft designcraft figcraft vectorcraft lightcraft effectcraft cadcraft mailcraft"
FAIL=0

for f in $FORKS; do
  r=${f#*/}
  gh repo view "Kojalytics/$r" --json name >/dev/null 2>&1 || gh repo fork "$f" --clone=false >/dev/null
  branch=$(gh api "repos/Kojalytics/$r" --jq .default_branch 2>/dev/null || echo main)
  gh repo sync "Kojalytics/$r" --branch "$branch" >/dev/null 2>&1 || { echo "✗ Kojalytics/$r: $branch could not follow $f"; FAIL=1; }
done
for r in $APP_COPIES; do
  sha=$(gh api "repos/storytold/$r/commits/main" --jq .sha 2>/dev/null) || { echo "✗ storytold/$r unreachable: upstream-main stays as it is"; FAIL=1; continue; }
  gh api -X PATCH "repos/Kojalytics/$r/git/refs/heads/upstream-main" -f sha="$sha" -F force=true >/dev/null 2>&1 \
    || gh api -X POST "repos/Kojalytics/$r/git/refs" -f ref=refs/heads/upstream-main -f sha="$sha" >/dev/null
done

# Every ArtCraft or UCS Labs commit an app builds from, as "<repo> <sha>".
pins() {
  for app in $APPS; do
    for ref in main koja-sync; do
      gh api -H "Accept: application/vnd.github.raw" "repos/Kojalytics/$app/contents/Cargo.lock?ref=$ref" 2>/dev/null \
        | grep -oE 'git\+https://github\.com/(storytold|UCSLabs)/[A-Za-z0-9_.-]+(\?[a-z]+=[^#]+)?#[0-9a-f]{40}' \
        | sed -E 's|git\+https://github\.com/[^/]+/([^?#]+)[^#]*#|\1 |'
      gh api -H "Accept: application/vnd.github.raw" "repos/Kojalytics/$app/contents/packaging/fonts.sh?ref=$ref" 2>/dev/null \
        | grep -oE 'revision=[0-9a-f]{40}' | sed 's/revision=/craft-fonts /'
    done
  done | sort -u
}

contains() { # contains <repo> <sha> <branch>: the branch of Kojalytics/<repo> has the commit
  case "$(gh api "repos/Kojalytics/$1/compare/$2...$3" --jq .status 2>/dev/null)" in ahead|identical) return 0 ;; esac
  return 1
}

N=0
while read -r repo sha; do
  [ -n "$repo" ] || continue
  N=$((N + 1))
  short=${sha:0:7}
  main=$(gh api "repos/Kojalytics/$repo" --jq .default_branch 2>/dev/null || echo main)
  if contains "$repo" "$sha" "$main" || contains "$repo" "$sha" upstream-main || contains "$repo" "$sha" "pin-$short"; then continue; fi
  if gh api -X POST "repos/Kojalytics/$repo/git/refs" -f ref="refs/heads/pin-$short" -f sha="$sha" >/dev/null 2>&1; then
    echo "+ Kojalytics/$repo: branch pin-$short keeps $sha"
  else
    echo "✗ Kojalytics/$repo: $sha is not in any copy and could not be pinned"; FAIL=1
  fi
done < <(pins)

[ "$N" -gt 0 ] || { echo "✗ found no pinned ArtCraft or UCS Labs commits at all: check the script"; exit 1; }
[ "$FAIL" = 0 ] && echo "OK: all $N pinned ArtCraft and UCS Labs commits are in Kojalytics copies" || exit 1
