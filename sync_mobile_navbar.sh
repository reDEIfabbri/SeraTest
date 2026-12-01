#!/usr/bin/env bash
# Companion to sync_navbar.sh: copies the mobile menu (<details> ... Menü ... </details>)
# from mobile_version.html into every mobile page linked in that menu.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

python3 - "$SCRIPT_DIR" <<'EOF'
import os
import re
import sys

root_dir = sys.argv[1]
source_path = os.path.join(root_dir, "mobile_version.html")

if not os.path.isfile(source_path):
    print(f"Error: mobile_version.html not found in {root_dir}", file=sys.stderr)
    sys.exit(1)

with open(source_path, "r", encoding="utf-8") as fh:
    source = fh.read()

menu_pattern = re.compile(r"<details>\s*<summary>(?:(?!</summary>).)*?Menü.*?</summary>.*?</details>", re.S)
menu_match = menu_pattern.search(source)
if not menu_match:
    print("Error: mobile menu (<details> ... Menü ... </details>) not found in mobile_version.html", file=sys.stderr)
    sys.exit(1)

source_menu = menu_match.group(0)

# Unique local .html targets listed in the menu (skip external links and the source itself)
hrefs = re.findall(r'<a\b[^>]*\bhref=["\']([^"\']+)["\']', source_menu, re.I)
targets = []
seen = set()
for href in hrefs:
    href = href.strip()
    if re.match(r"^(?:https?:|mailto:|tel:|javascript:|#)", href, re.I):
        continue
    rel = href.split("#", 1)[0].split("?", 1)[0].lstrip("/")
    if not rel.lower().endswith(".html") or rel == "mobile_version.html":
        continue
    if rel not in seen:
        seen.add(rel)
        targets.append(rel)

# Subpages keep a "Kezdőlap" link to the mobile home page as the first item.
home_item = '<li><a href="/mobile_version.html">Kezdőlap</a></li>'
if "/mobile_version.html" in source_menu:
    sub_menu = source_menu
else:
    sub_menu = re.sub(r"(<ul>\s*)", lambda m: m.group(1) + home_item + "\n", source_menu, count=1)

# Menu links use mixed-case names (e.g. /Galeria.html); the mobile page may differ only by case,
# so also consider every file in the directory that matches a target case-insensitively.
files_by_lower = {}
for name in os.listdir(root_dir):
    if name.lower().endswith(".html"):
        files_by_lower.setdefault(name.lower(), []).append(name)

processed = set()
for target in targets:
    candidates = files_by_lower.get(target.lower())
    if not candidates:
        print(f"Warning: {target} not found, skipping", file=sys.stderr)
        continue
    for name in sorted(candidates):
        if name in processed:
            continue
        processed.add(name)
        path = os.path.join(root_dir, name)
        with open(path, "r", encoding="utf-8") as fh:
            content = fh.read()
        if not menu_pattern.search(content):
            print(f"Skipped (no mobile menu): {name}")
            continue
        new_content = menu_pattern.sub(lambda _: sub_menu, content, count=1)
        if new_content != content:
            with open(path, "w", encoding="utf-8") as fh:
                fh.write(new_content)
            print(f"Updated: {name}")
        else:
            print(f"Unchanged: {name}")
EOF
