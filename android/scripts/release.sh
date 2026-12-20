#!/usr/bin/env bash
#
# Release a new version of the MagicBlox Android reader to Maven Central.
#
#   android/scripts/release.sh 2.0.0            # build, sign, upload, tag
#   android/scripts/release.sh 2.0.0 --dry-run  # build the bundle unsigned and stop
#
# A real release needs:
#   CENTRAL_USERNAME, CENTRAL_PASSWORD   a user token from central.sonatype.com
#                                        (Account > Generate User Token)
#   a GPG key                            in your gpg keyring, or as SIGNING_KEY and
#                                        SIGNING_PASSWORD in the environment
#
# The upload is validated by Maven Central and then waits for you to press
# "Publish" at https://central.sonatype.com/publishing/deployments. A published
# version can never be changed or removed, so that last click stays manual.
# Set CENTRAL_PUBLISHING_TYPE=AUTOMATIC to publish without the click.
#
# The release is tagged android-<version>. (Plain <version> tags belong to the
# iOS reader, because Swift Package Manager reads those.)

set -euo pipefail

VERSION="${1:-}"
DRY_RUN=false
if [[ "${2:-}" == "--dry-run" ]]; then DRY_RUN=true; fi

MODULE="MagicBloxReader"
PUBLISHING_TYPE="${CENTRAL_PUBLISHING_TYPE:-USER_MANAGED}"

die() { echo "error: $*" >&2; exit 1; }

# the android/ folder
cd "$(dirname "$0")/.."

[[ "$VERSION" =~ ^[0-9]+(\.[0-9]+){1,2}$ ]] \
  || die "usage: android/scripts/release.sh <version> [--dry-run]   e.g. 2.0.0"
[[ -f gradle.properties && -d "$MODULE" ]] \
  || die "gradle.properties and $MODULE/ must be next to scripts/"

TAG="android-$VERSION"
ARTIFACT_ID="$(sed -n 's/^POM_ARTIFACT_ID=//p' gradle.properties)"
[[ -n "$ARTIFACT_ID" ]] || die "POM_ARTIFACT_ID is missing from gradle.properties"

GRADLE_ARGS=(":$MODULE:centralBundle" "-PVERSION_NAME=$VERSION")

if ! $DRY_RUN; then
  [[ -n "${CENTRAL_USERNAME:-}" && -n "${CENTRAL_PASSWORD:-}" ]] \
    || die "set CENTRAL_USERNAME and CENTRAL_PASSWORD (Maven Central user token)"
  [[ -z "$(git status --porcelain)" ]] \
    || die "working tree is not clean; commit or stash your changes first"
  git fetch --quiet --tags origin
  if git rev-parse -q --verify "refs/tags/$TAG" >/dev/null; then
    die "tag $TAG already exists"
  fi
  GRADLE_ARGS+=("-PsignRelease")
fi

# 1. build the AAR and the Maven Central bundle
echo "Building $ARTIFACT_ID $VERSION"
./gradlew "${GRADLE_ARGS[@]}"

BUNDLE="$MODULE/build/central/$ARTIFACT_ID-$VERSION-central-bundle.zip"
[[ -f "$BUNDLE" ]] || die "expected bundle not found: $BUNDLE"
echo "Bundle: android/$BUNDLE"
unzip -l "$BUNDLE"

if $DRY_RUN; then
  echo "Dry run finished: the bundle was built unsigned and nothing was uploaded or tagged."
  exit 0
fi

# 2. upload to the Maven Central Portal
echo "Uploading to Maven Central ($PUBLISHING_TYPE)"
AUTH="$(printf '%s:%s' "$CENTRAL_USERNAME" "$CENTRAL_PASSWORD" | base64 | tr -d '\n')"
DEPLOYMENT_ID="$(curl --fail --silent --show-error --request POST \
  --header "Authorization: Bearer $AUTH" \
  --form "bundle=@$BUNDLE" \
  "https://central.sonatype.com/api/v1/publisher/upload?name=$ARTIFACT_ID-$VERSION&publishingType=$PUBLISHING_TYPE")"
echo "Uploaded. Deployment id: $DEPLOYMENT_ID"

# 3. record the version, tag and push
sed -E -i.bak "s/^VERSION_NAME=.*/VERSION_NAME=$VERSION/" gradle.properties
rm -f gradle.properties.bak
git add gradle.properties
if ! git diff --cached --quiet; then
  git commit --quiet -m "Release Android $VERSION"
fi
git tag -a "$TAG" -m "$ARTIFACT_ID $VERSION"
BRANCH="$(git rev-parse --abbrev-ref HEAD)"
git push --quiet origin "$BRANCH"
git push --quiet origin "$TAG"

if [[ "$PUBLISHING_TYPE" == "USER_MANAGED" ]]; then
  echo "Done. Open https://central.sonatype.com/publishing/deployments and press Publish."
else
  echo "Done. $ARTIFACT_ID $VERSION will appear on Maven Central once validation passes."
fi
