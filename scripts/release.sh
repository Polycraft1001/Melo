#!/usr/bin/env bash
# Publishes the version set in project.yml: builds the IPA, creates the GitHub release vX.Y.Z,
# then adds the version to source.json (SideStore / AltStore) and pushes it to main.
# Needs docs/releases/X.Y.Z.md: its first line is the short description shown in SideStore.
# Requires gh (GH_TOKEN), jq, python3 and xcodegen.
set -euo pipefail
cd "$(dirname "$0")/.."

# project.yml is written in JSON syntax.
version=$(jq -er '.settings.base.MARKETING_VERSION' project.yml)
build=$(jq -er '.settings.base.CURRENT_PROJECT_VERSION' project.yml)
tag="v$version"
notes="docs/releases/$version.md"

[ -s "$notes" ] || { echo "error: $notes est absent"; exit 1; }
if gh release view "$tag" >/dev/null 2>&1; then
  echo "error: la release $tag existe déjà"
  exit 1
fi

bash scripts/build-ipa.sh

gh release create "$tag" dist/Melo.ipa \
  --target "$(git rev-parse HEAD)" --title "Melo $version" --notes-file "$notes"

VERSION="$version" BUILD="$build" NOTES="$notes" python3 - <<'PY'
import datetime
import json
import os

version = os.environ["VERSION"]
with open(os.environ["NOTES"], encoding="utf-8") as f:
    summary = f.readline().strip()
with open("source.json", encoding="utf-8") as f:
    source = json.load(f)

versions = source["apps"][0]["versions"]
versions[:] = [v for v in versions if v["version"] != version]
versions.insert(0, {
    "version": version,
    "buildVersion": os.environ["BUILD"],
    "date": datetime.date.today().isoformat(),
    "localizedDescription": summary,
    "downloadURL": f"https://github.com/Polycraft1001/Melo/releases/download/v{version}/Melo.ipa",
    "size": os.path.getsize("dist/Melo.ipa"),
    "minOSVersion": "17.0",
})

with open("source.json", "w", encoding="utf-8") as f:
    json.dump(source, f, ensure_ascii=False, indent=2)
    f.write("\n")
PY

git add source.json
git commit -m "docs: version $version dans la source SideStore"
git pull --rebase --autostash origin main
git push origin HEAD:main
echo "Release $tag publiée"
