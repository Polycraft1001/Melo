#!/usr/bin/env bash
# Publishes a new version without any file to edit by hand:
#   1. picks the next version from the latest GitHub release, and the next build number;
#   2. writes the notes from the commits since that release (feat:, fix:, perf:);
#   3. builds the IPA and creates the GitHub release vX.Y.Z;
#   4. updates project.yml and source.json (SideStore / AltStore) and pushes them to main.
#
# Optional environment variables:
#   BUMP     automatique (default: mineure if there is a feat: commit, else correctif),
#            correctif, mineure or majeure
#   SUMMARY  short description shown in SideStore
# Optional file: docs/releases/X.Y.Z.md replaces the generated notes (first line = short description).
# Requires gh (GH_TOKEN), jq, python3 and xcodegen.
set -euo pipefail
cd "$(dirname "$0")/.."

# The notes need the commits and tags since the latest release.
if [ "$(git rev-parse --is-shallow-repository)" = true ]; then
  git fetch --quiet --unshallow --tags origin
else
  git fetch --quiet --tags origin
fi

last=$(gh release view --json tagName --jq .tagName)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

LAST="$last" WORK="$work" python3 - <<'PY'
import json
import os
import re
import subprocess
from pathlib import Path

last = os.environ["LAST"]
work = Path(os.environ["WORK"])
bump = os.environ.get("BUMP") or "automatique"
summary = (os.environ.get("SUMMARY") or "").strip()

log = subprocess.run(
    ["git", "log", f"{last}..HEAD", "--no-merges", "--reverse", "--format=%s"],
    check=True, capture_output=True, text=True, encoding="utf-8",
).stdout
changes = {"feat": [], "fix": [], "perf": []}
for subject in log.splitlines():
    match = re.match(r"(feat|fix|perf)(?:\([^)]*\))?!?:\s*(.+)", subject)
    if match:
        text = match[2].strip()
        changes[match[1]].append(text[0].upper() + text[1:])

# Next version and build number.
if bump == "automatique":
    bump = "mineure" if changes["feat"] else "correctif"
major, minor, patch = (int(part) for part in last.lstrip("v").split("."))
numbers = {
    "correctif": (major, minor, patch + 1),
    "mineure": (major, minor + 1, 0),
    "majeure": (major + 1, 0, 0),
}
if bump not in numbers:
    raise SystemExit(f"error: type de version inconnu : {bump}")
version = ".".join(str(number) for number in numbers[bump])

project = Path("project.yml").read_text(encoding="utf-8")  # written in JSON syntax
source = json.loads(Path("source.json").read_text(encoding="utf-8"))
builds = [int(entry["buildVersion"]) for entry in source["apps"][0]["versions"]]
builds.append(int(json.loads(project)["settings"]["base"]["CURRENT_PROJECT_VERSION"]))
build = str(max(builds) + 1)

for key, value in (("MARKETING_VERSION", version), ("CURRENT_PROJECT_VERSION", build)):
    project, count = re.subn(rf'("{key}":\s*")[^"]*(")', rf"\g<1>{value}\g<2>", project)
    if count != 1:
        raise SystemExit(f"error: {key} introuvable dans project.yml")
Path("project.yml").write_text(project, encoding="utf-8")

# Notes: the optional file, else the commits.
written = Path(f"docs/releases/{version}.md")
if written.is_file() and written.read_text(encoding="utf-8").strip():
    notes = written.read_text(encoding="utf-8").strip()
    summary = summary or notes.splitlines()[0].strip()
else:
    main_changes = changes["feat"] or changes["fix"] or changes["perf"]
    if not summary:
        summary = ". ".join(text.rstrip(".") for text in main_changes[:3]) or "Corrections et améliorations"
        summary += "."
    parts = [summary]
    for kind, title in (("feat", "Nouveautés"), ("fix", "Corrections"), ("perf", "Performances")):
        if changes[kind]:
            parts.append(f"## {title}\n\n" + "\n".join(f"- {text}" for text in changes[kind]))
    parts.append("IPA à installer avec SideStore ou AltStore, qui la re-signent (iOS 17 minimum).")
    notes = "\n\n".join(parts)

for name, text in (("version", version), ("build", build), ("summary", summary), ("notes.md", notes + "\n")):
    (work / name).write_text(text, encoding="utf-8")
PY

version=$(cat "$work/version")
build=$(cat "$work/build")
tag="v$version"
echo "Publication de $tag (build $build), après $last"
cat "$work/notes.md"

if gh release view "$tag" >/dev/null 2>&1; then
  echo "error: la release $tag existe déjà"
  exit 1
fi

bash scripts/build-ipa.sh

gh release create "$tag" dist/Melo.ipa \
  --target "$(git rev-parse HEAD)" --title "Melo $version" --notes-file "$work/notes.md"

# SideStore caches images by address: the address changes whenever icon.png does.
icon=$(git rev-parse HEAD:icon.png | cut -c1-8)

VERSION="$version" BUILD="$build" ICON="$icon" WORK="$work" python3 - <<'PY'
import datetime
import json
import os

version = os.environ["VERSION"]
with open(os.path.join(os.environ["WORK"], "summary"), encoding="utf-8") as f:
    summary = f.read()
with open("source.json", encoding="utf-8") as f:
    source = json.load(f)

icon_url = f"https://raw.githubusercontent.com/toussaintrgn/Melo/main/icon.png?v={os.environ['ICON']}"
source["iconURL"] = icon_url
source["apps"][0]["iconURL"] = icon_url

versions = source["apps"][0]["versions"]
versions[:] = [v for v in versions if v["version"] != version]
versions.insert(0, {
    "version": version,
    "buildVersion": os.environ["BUILD"],
    "date": datetime.date.today().isoformat(),
    "localizedDescription": summary,
    "downloadURL": f"https://github.com/toussaintrgn/Melo/releases/download/v{version}/Melo.ipa",
    "size": os.path.getsize("dist/Melo.ipa"),
    "minOSVersion": "17.0",
})

with open("source.json", "w", encoding="utf-8") as f:
    json.dump(source, f, ensure_ascii=False, indent=2)
    f.write("\n")
PY

git add project.yml source.json
git commit -m "docs: version $version dans la source SideStore"
git pull --rebase --autostash origin main
git push origin HEAD:main
echo "Release $tag publiée"
