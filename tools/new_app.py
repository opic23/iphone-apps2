#!/usr/bin/env python3
"""Makes a new blank white app:  python3 tools/new_app.py Timer
Creates apps/Timer/ with its own project.yml, app.json, icon and a starter screen.
Never touches an existing folder."""
import json
import pathlib
import shutil
import sys

root = pathlib.Path(__file__).resolve().parent.parent
name = sys.argv[1] if len(sys.argv) > 1 else sys.exit("usage: new_app.py Name")
if not name.isidentifier():
    sys.exit("Name must be letters/digits only, starting with a letter (e.g. Timer, PackPlayer)")
target = root / "apps" / name
if target.exists():
    sys.exit(f"apps/{name} already exists - pick another name")

bundle = f"com.consu.{name.lower()}"
(target / "Sources").mkdir(parents=True)
icon_src = root / "apps" / "Chores" / "Assets.xcassets"
shutil.copytree(icon_src, target / "Assets.xcassets")

yml = (root / "apps" / "Chores" / "project.yml").read_text()
yml = yml.replace("Chores", name).replace("com.consu.chores", bundle)
(target / "project.yml").write_text(yml)

(target / "app.json").write_text(json.dumps({
    "displayName": name, "bundleIdentifier": bundle, "version": "1.0",
    "minOS": "17.0", "tint": "#34C759", "description": name,
}, indent=2) + "\n")

(target / "Sources" / f"{name}App.swift").write_text(f"""import SwiftUI

@main
struct {name}App: App {{
    var body: some Scene {{
        WindowGroup {{
            ContentView().preferredColorScheme(.light)
        }}
    }}
}}

struct ContentView: View {{
    var body: some View {{
        Color.white.ignoresSafeArea()
    }}
}}
""")
print(f"made apps/{name} (bundle {bundle}). Push to build it.")
