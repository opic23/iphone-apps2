#!/bin/bash
# Builds every app in apps/ into dist/<Name>.ipa (unsigned; SideStore signs it on the phone).
# Runs on GitHub's free cloud Mac. BUILD = the build number.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD="${BUILD:-1}"
mkdir -p "$ROOT/dist"

for dir in "$ROOT"/apps/*/; do
  name="$(basename "$dir")"
  [ -f "$dir/project.yml" ] || continue
  echo "=== $name ==="
  version="$(python3 -c "import json,sys;print(json.load(open(sys.argv[1]))['version'])" "$dir/app.json")"
  bundle="$(python3 -c "import json,sys;print(json.load(open(sys.argv[1]))['bundleIdentifier'])" "$dir/app.json")"

  (cd "$dir" && xcodegen generate --quiet)

  xcodebuild -quiet \
    -project "$dir/$name.xcodeproj" \
    -target "$name" \
    -configuration Release \
    -sdk iphoneos \
    SYMROOT="$ROOT/build/$name" \
    PRODUCT_BUNDLE_IDENTIFIER="$bundle" \
    MARKETING_VERSION="$version.$BUILD" \
    CURRENT_PROJECT_VERSION="$BUILD" \
    CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" \
    build

  stage="$ROOT/build/$name/ipa"
  mkdir -p "$stage/Payload"
  cp -R "$ROOT/build/$name/Release-iphoneos/$name.app" "$stage/Payload/"
  (cd "$stage" && zip -qry "$ROOT/dist/$name.ipa" Payload)
  echo "built dist/$name.ipa"
done
