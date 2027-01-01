#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
BUILD="${1:-1}"
if ! command -v xcodegen >/dev/null 2>&1; then
  brew install xcodegen
fi
xcodegen generate
rm -rf build Payload
mkdir -p build
xcodebuild -project MingNianJinRi.xcodeproj -scheme MingNianJinRi \
  -configuration Release -sdk iphoneos \
  -derivedDataPath build/DerivedData \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO \
  CURRENT_PROJECT_VERSION="$BUILD" \
  build
APP=$(find build/DerivedData/Build/Products -maxdepth 2 -name "MingNianJinRi.app" | head -1)
test -n "$APP"
mkdir -p Payload
cp -R "$APP" Payload/
python3 scripts/package_ipa.py Payload "MingNianJinRi-0.1.0-build${BUILD}.ipa"
echo "PACKAGE_OK build=${BUILD}"
ls -lh "MingNianJinRi-0.1.0-build${BUILD}.ipa"
