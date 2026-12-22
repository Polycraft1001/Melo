#!/usr/bin/env bash
# Builds an unsigned dist/Melo.ipa for SideStore / AltStore (they re-sign it on the device).
# Then: create a GitHub release vX.Y.Z with dist/Melo.ipa attached, and update
# "version", "buildVersion", "date", "downloadURL" and "size" in source.json.
set -euo pipefail
cd "$(dirname "$0")/.."

xcodegen generate
rm -rf dist && mkdir -p dist
xcodebuild archive -project Melo.xcodeproj -scheme Melo -configuration Release \
  -destination "generic/platform=iOS" -archivePath dist/Melo.xcarchive \
  -clonedSourcePackagesDirPath .build/spm \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY=""

mkdir dist/Payload
cp -R dist/Melo.xcarchive/Products/Applications/Melo.app dist/Payload/
(cd dist && zip -qry Melo.ipa Payload && rm -rf Payload)

app=dist/Melo.xcarchive/Products/Applications/Melo.app/Info.plist
echo "IPA     : dist/Melo.ipa"
echo "version : $(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$app")"
echo "build   : $(/usr/libexec/PlistBuddy -c 'Print CFBundleVersion' "$app")"
echo "size    : $(stat -f%z dist/Melo.ipa)"
