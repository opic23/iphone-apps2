#!/usr/bin/env python3
"""Writes source.json, the list SideStore reads to show your apps and their updates.
Old versions are kept in each app's "versions" list, newest first."""
import datetime
import json
import os
import pathlib

root = pathlib.Path(__file__).resolve().parent.parent
repo = os.environ["GITHUB_REPOSITORY"]          # e.g. yourname/iphone-apps
owner = repo.split("/")[0]
build = os.environ["BUILD"]
tag = f"build-{build}"
now = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")

src_path = root / "source.json"
old = json.loads(src_path.read_text()) if src_path.exists() else {}
old_apps = {a["bundleIdentifier"]: a for a in old.get("apps", [])}

apps = []
for meta_path in sorted((root / "apps").glob("*/app.json")):
    meta = json.loads(meta_path.read_text())
    name = meta_path.parent.name
    ipa = root / "dist" / f"{name}.ipa"
    if not ipa.exists():
        continue
    version = f'{meta["version"]}.{build}'
    url = f"https://github.com/{repo}/releases/download/{tag}/{name}.ipa"
    size = ipa.stat().st_size
    entry = {
        "version": version,
        "buildVersion": build,
        "date": now,
        "downloadURL": url,
        "size": size,
        "minOSVersion": meta.get("minOS", "17.0"),
        "localizedDescription": f"Build {build}",
    }
    previous = old_apps.get(meta["bundleIdentifier"], {}).get("versions", [])
    apps.append({
        "name": meta.get("displayName", name),
        "bundleIdentifier": meta["bundleIdentifier"],
        "developerName": owner,
        "subtitle": meta.get("description", name),
        "localizedDescription": meta.get("description", name),
        "iconURL": f"https://raw.githubusercontent.com/{repo}/main/apps/{name}/Assets.xcassets/AppIcon.appiconset/icon.png",
        "tintColor": meta.get("tint", "#34C759"),
        "category": "utilities",
        "screenshots": [],
        "versions": [entry] + previous,
        # older SideStore/AltStore builds read these top-level fields
        "version": version,
        "versionDate": now,
        "downloadURL": url,
        "size": size,
        "appPermissions": {"entitlements": [], "privacy": {}},
    })

source = {
    "name": f"{owner}'s apps",
    "identifier": f"io.github.{owner.lower()}.apps",
    "subtitle": "",
    "iconURL": apps[0]["iconURL"] if apps else "",
    "tintColor": "#34C759",
    "website": f"https://github.com/{repo}",
    "apps": apps,
    "news": [],
}
src_path.write_text(json.dumps(source, indent=2) + "\n")
print(f"source.json: {len(apps)} app(s), build {build}")
