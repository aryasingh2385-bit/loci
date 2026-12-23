#!/usr/bin/env python3
"""Adds a release to sidestore.json, the SideStore/AltStore source for Loci.

Usage: scripts/update-source.py <version> <ipa path> <download url>
CI runs this after publishing a release, so SideStore shows the update.
"""
import datetime
import json
import os
import re
import sys

version, ipa, url = sys.argv[1], sys.argv[2], sys.argv[3]
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
source_path = os.path.join(root, "sidestore.json")

# What changed: the CHANGELOG section for this version, as plain lines.
notes = ""
with open(os.path.join(root, "CHANGELOG.md"), encoding="utf-8") as f:
    m = re.search(r"^## " + re.escape(version) + r"\b.*?\n(.*?)(?=^## |\Z)", f.read(), re.S | re.M)
if m:
    # A bare [[note]] link ending a line means nothing in SideStore; other links keep their text.
    notes = re.sub(r"(?<=[.!?]) (See )?(\[\[[^\]]+\]\][.]?(\s·\s)?)+$", "", m.group(1), flags=re.M)
    notes = re.sub(r"\[\[([^\]|]+)(\|[^\]]*)?\]\]", r"\1", notes).strip()

with open(source_path, encoding="utf-8") as f:
    source = json.load(f)

app = source["apps"][0]
entry = {
    "version": version,
    "date": datetime.date.today().isoformat(),
    "localizedDescription": notes or f"Loci {version}",
    "downloadURL": url,
    "size": os.path.getsize(ipa),
    "minOSVersion": "17.0",
}
app["versions"] = [entry] + [v for v in app.get("versions", []) if v.get("version") != version]
app["versions"] = app["versions"][:10]

with open(source_path, "w", encoding="utf-8") as f:
    json.dump(source, f, indent=2, ensure_ascii=False)
    f.write("\n")
print(f"sidestore.json now lists {version} ({entry['size']} bytes)")
