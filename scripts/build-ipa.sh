#!/usr/bin/env bash
# Builds dist/Melo.ipa (ad-hoc signature, no certificate) for SideStore / AltStore (they re-sign it on the device).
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

# Ad-hoc signature: it only carries the entitlements. SideStore reads them to know that the app and
# its widgets need the app group; without them the widgets stay empty.
bundle=dist/Melo.xcarchive/Products/Applications/Melo.app
codesign --force --sign - --generate-entitlement-der \
  --entitlements MeloWidgets/MeloWidgets.entitlements "$bundle/PlugIns/MeloWidgets.appex"
codesign --force --sign - --generate-entitlement-der \
  --entitlements Melo/Resources/Melo.entitlements "$bundle"
codesign --verify --deep --strict "$bundle"

mkdir dist/Payload
cp -R dist/Melo.xcarchive/Products/Applications/Melo.app dist/Payload/
(cd dist && zip -qry Melo.ipa Payload && rm -rf Payload)

app=dist/Melo.xcarchive/Products/Applications/Melo.app/Info.plist
echo "IPA     : dist/Melo.ipa"
echo "version : $(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$app")"
echo "build   : $(/usr/libexec/PlistBuddy -c 'Print CFBundleVersion' "$app")"
echo "size    : $(stat -f%z dist/Melo.ipa)"
