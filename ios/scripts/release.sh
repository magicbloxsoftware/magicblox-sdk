#!/usr/bin/env bash
#
# Release a new version of the iOS reader (MagicBloxSwift).
#
#   ios/scripts/release.sh 1.40.0            # release
#   ios/scripts/release.sh 1.40.0 --dry-run  # show what would happen, change nothing
#
# What it does:
#   1. checks the working tree is clean and the version is new
#   2. sets the version in MagicBloxSwift.podspec, commits, tags and pushes.
#      The tag is all Swift Package Manager and `pod ..., :git =>` installs need.
#   3. if you keep a CocoaPods specs repo, copies the podspec into it and pushes.
#      Set SPECS_REPO_DIR to its local clone; without it this step is skipped.
#
# iOS releases are tagged with the plain version (1.40.0), because Swift Package
# Manager only reads tags of that shape. Android releases use android-<version>.

set -euo pipefail

VERSION="${1:-}"
DRY_RUN=false
if [[ "${2:-}" == "--dry-run" ]]; then DRY_RUN=true; fi

PODSPEC="MagicBloxSwift.podspec"
POD_NAME="MagicBloxSwift"

die() { echo "error: $*" >&2; exit 1; }
run() {
  if $DRY_RUN; then echo "  would run: $*"; else "$@"; fi
}

# the repository root (Package.swift and the podspec live there)
cd "$(dirname "$0")/../.."
SPECS_REPO_DIR="${SPECS_REPO_DIR:-}"

[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] \
  || die "usage: ios/scripts/release.sh <major.minor.patch> [--dry-run]   e.g. 1.40.0"

[[ -f "$PODSPEC" && -f "Package.swift" ]] \
  || die "$PODSPEC and Package.swift must be at the repository root"

[[ -z "$(git status --porcelain)" ]] \
  || die "working tree is not clean; commit or stash your changes first"

git fetch --quiet --tags origin
if git rev-parse -q --verify "refs/tags/$VERSION" >/dev/null; then
  die "tag $VERSION already exists"
fi

# This repo is installed by customers, so nothing secret may ship in it.
if grep -rnE '"secretKey"[[:space:]]*:' ios/MagicBloxSwift >/dev/null 2>&1; then
  die "a hard-coded secretKey is in the library sources; remove it before releasing"
fi

BRANCH="$(git rev-parse --abbrev-ref HEAD)"
echo "Releasing $POD_NAME $VERSION from branch $BRANCH"

# 1. version bump
if $DRY_RUN; then
  echo "  would set spec.version to \"$VERSION\" in $PODSPEC"
else
  sed -E -i.bak "s/(spec\.version[[:space:]]*=[[:space:]]*\")[^\"]+(\")/\1$VERSION\2/" "$PODSPEC"
  rm -f "$PODSPEC.bak"
  grep -q "\"$VERSION\"" "$PODSPEC" || die "could not update the version in $PODSPEC"
fi

# 2. commit, tag, push
run git add "$PODSPEC"
if $DRY_RUN || ! git diff --cached --quiet; then
  run git commit --quiet -m "Release iOS $VERSION"
fi
run git tag -a "$VERSION" -m "$POD_NAME $VERSION"
run git push --quiet origin "$BRANCH"
run git push --quiet origin "$VERSION"

# 3. optional CocoaPods specs repo
if [[ -n "$SPECS_REPO_DIR" ]]; then
  [[ -d "$SPECS_REPO_DIR/.git" ]] || die "SPECS_REPO_DIR ($SPECS_REPO_DIR) is not a git repository"
  DEST="$SPECS_REPO_DIR/$POD_NAME/$VERSION"
  echo "Updating specs repo at $SPECS_REPO_DIR"
  run git -C "$SPECS_REPO_DIR" pull --quiet --ff-only
  run mkdir -p "$DEST"
  run cp "$PODSPEC" "$DEST/$PODSPEC"
  run git -C "$SPECS_REPO_DIR" add "$POD_NAME/$VERSION"
  run git -C "$SPECS_REPO_DIR" commit --quiet -m "[Add] $POD_NAME $VERSION"
  run git -C "$SPECS_REPO_DIR" push --quiet
fi

if $DRY_RUN; then
  echo "Dry run finished; nothing was changed."
else
  echo "Done. $POD_NAME $VERSION is released."
fi
