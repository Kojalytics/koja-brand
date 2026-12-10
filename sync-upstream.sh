#!/usr/bin/env bash
# Brings one Koja app up to the newest ArtCraft release and rebrands it again:
#
#   brand/sync-upstream.sh wordcraft "Koja Write"      (in Kojalytics-Apps, or CI with BRAND/APPS set)
#
# 1. finds the newest release tag of storytold/<id> (or the source apps.sh names); stops (exit 0)
#    when we already have it
# 2. merges it on branch koja-sync; where ArtCraft and Kojalytics changed the same lines, ArtCraft's
#    code wins (keeps the app correct) and the branding is applied again in step 3
# 3. brand/rebrand.sh, then brand/brand-guard.sh: nothing ArtCraft/Craft/Discord may be visible
# 4. tests; on success a commit "Update to <X>Craft <version>" on koja-sync (not pushed, not merged)
# Exit 0 = up to date or ready, 1 = blocked (guard, merge or tests): a person must look.
set -euo pipefail
ID="${1:?usage: sync-upstream.sh <app-id> <KojaName>}"
NEW="${2:?usage: sync-upstream.sh <app-id> <KojaName>}"
# Named as on kojalytics.com ("Koja Write"): the rename and the guard use the website's names.
case "$NEW" in "Koja "*) export KOJA_NAMES=1 ;; esac
BRAND="${BRAND:-$(cd "$(dirname "$0")" && pwd)}"
source "$BRAND/apps.sh"
OLD="$(original_name "$ID")"
APPS="${APPS:-$(dirname "$BRAND")}"
cd "$APPS/$ID"
export PATH="$HOME/.cargo/bin:$PATH"

git remote get-url upstream >/dev/null 2>&1 || git remote add upstream "https://github.com/$(upstream_repo "$ID").git"
git fetch -q upstream --tags
LATEST=$(git ls-remote --tags --refs upstream 'v*' | sed 's|.*refs/tags/||' | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' | sort -V | tail -1)
OURS="v$(grep -m1 -E '^version = "' Cargo.toml | cut -d'"' -f2)"
if [ "$(printf '%s\n%s\n' "$OURS" "$LATEST" | sort -V | tail -1)" = "$OURS" ]; then
  echo "$NEW is up to date ($OURS, ArtCraft $LATEST)"; exit 0
fi
echo "==> $NEW $OURS → $OLD $LATEST"

[ -z "$(git status --porcelain --untracked-files=no)" ] || { echo "error: $ID has uncommitted changes" >&2; exit 1; }
git switch -q -C koja-sync
if ! git merge -q --no-edit -X theirs "$LATEST"; then
  # What -X theirs can't settle: a file one side deleted. ArtCraft's GitHub workflows stay deleted;
  # anything else takes ArtCraft's side (kept if they kept it, gone if they removed it).
  # The list is read first: a `git diff` still running beside `git add` would hold index.lock.
  CONFLICTS=$(git diff --name-only --diff-filter=U)
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    if [[ "$f" == .github/workflows/* ]] || [ ! -e "$f" ]; then git rm -q --cached --ignore-unmatch -- "$f"; rm -f -- "$f"
    else git add -- "$f"; fi
  done <<<"$CONFLICTS"
  [ -z "$(git diff --name-only --diff-filter=U)" ] && git commit -q --no-edit \
    || { echo "BLOCKED: merge of $LATEST has conflicts the script can't settle" >&2; git diff --name-only --diff-filter=U >&2; git merge --abort; exit 1; }
fi
# Translation catalogs are data: take ArtCraft's as they are (all languages stay in step); rebrand.sh
# renames them the same way it renames the code, so keys and code strings match again.
CATALOGS=$(git ls-tree -r --name-only "$LATEST" -- crates apps | grep -E '/(i18n|locales?)/[^/]+\.(tsv|ftl|po|pot|json|toml)$' || true)
if [ -n "$CATALOGS" ]; then printf '%s\n' "$CATALOGS" | tr '\n' '\0' | xargs -0 git checkout "$LATEST" --; fi
# Only Kojalytics' own workflows run in these repos: drop any ArtCraft added or brought back.
for w in $(git ls-files .github/workflows); do
  case "$(basename "$w")" in koja-sync.yml | kojalytics-release.yml | kojalytics-windows.yml | kojalytics-publish.yml | kojalytics-ask.yml | kojalytics-approve.yml) ;; *) git rm -q -- "$w" ;; esac
done

bash "$BRAND/rebrand.sh" "$ID" "$NEW" >"$APPS/$ID-rebrand.log" 2>&1 || { echo "BLOCKED: rebrand.sh failed (see $ID-rebrand.log)" >&2; exit 1; }
bash "$BRAND/brand-guard.sh" . "$ID" || { echo "BLOCKED: branding guard failed: fix and run again" >&2; exit 1; }
# KOJA_DRY=1: stop here (merge, rebrand and guard only), to check an app quickly before the tests.
if [ -n "${KOJA_DRY:-}" ]; then echo "DRY: $NEW ${LATEST#v} merged, rebranded, guard clean"; exit 0; fi

# Tests: a failure blocks only when ArtCraft's own release passes that test (their bugs aren't ours).
failed() { grep -E '^[^ ]+ --- FAILED$' "$1" | sed 's/ --- FAILED$//' | sort -u; }
# Koja Mail ships without a Microsoft sign-in until Kojalytics has its own app id; its sign-in tests
# need one, so the tests (only) get a placeholder.
TEST_MS_ID=00000000-0000-0000-0000-000000000000
if ! MAILCRAFT_MS_CLIENT_ID=$TEST_MS_ID cargo test --release --workspace --no-fail-fast -q >"$APPS/$ID-tests.log" 2>&1; then
  OURS_FAILED=$(failed "$APPS/$ID-tests.log")
  UP="$APPS/.$ID-upstream"
  git worktree add -q --detach "$UP" "$LATEST"
  for pkg in $(grep -oE 'to rerun pass `-p [^ ]+ [^`]*`' "$APPS/$ID-tests.log" | sed -E 's/.*`(.*)`/\1/' | tr ' ' '#' | sort -u); do
    (cd "$UP" && CARGO_TARGET_DIR="$APPS/$ID/target" MAILCRAFT_MS_CLIENT_ID=$TEST_MS_ID cargo test --release -q ${pkg//#/ } --no-fail-fast) >>"$APPS/$ID-upstream-tests.log" 2>&1 || true
  done
  git worktree remove --force "$UP"
  NEW_FAILED=$(comm -23 <(printf '%s\n' "$OURS_FAILED") <(failed "$APPS/$ID-upstream-tests.log"))
  if [ -n "$NEW_FAILED" ]; then
    echo "BLOCKED: tests that pass in $OLD ${LATEST#v} fail in $NEW (see $ID-tests.log):" >&2
    printf '  %s\n' $NEW_FAILED >&2; exit 1
  fi
  echo "tests: only failures ArtCraft's release has too:"; printf '  %s\n' $OURS_FAILED
fi

git add -A
git commit -q -m "Update to $OLD ${LATEST#v} (rebranded as $NEW)"
echo "READY: $NEW ${LATEST#v} on branch koja-sync (brand guard and tests passed)"
