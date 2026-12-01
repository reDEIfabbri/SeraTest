#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

python3 - "$SCRIPT_DIR" <<'EOF'
import os
import re
import sys

root_dir = sys.argv[1]
index_path = os.path.join(root_dir, "index.html")

if not os.path.isfile(index_path):
    print(f"Error: index.html not found in {root_dir}", file=sys.stderr)
    sys.exit(1)

with open(index_path, "r", encoding="utf-8") as fh:
    index_content = fh.read()

nav_pattern = re.compile(r'(<nav\s+id=["\']navigation-bar["\']\s*>.*?</nav>)', re.S)
nav_match = nav_pattern.search(index_content)
if not nav_match:
    print('Error: <nav id="navigation-bar">...</nav> not found in index.html', file=sys.stderr)
    sys.exit(1)

source_nav = nav_match.group(1)

# Extract unique local .html targets from index.html navbar (ignoring comments and external URLs)
clean_nav = re.sub(r"<!--.*?-->", "", source_nav, flags=re.S)
hrefs = re.findall(r'<a\b[^>]*\bhref=["\']([^"\']+)["\']', clean_nav, re.I)

targets = []
seen = set()
for href in hrefs:
    href_stripped = href.strip()
    if re.match(r"^(?:https?:|mailto:|tel:|javascript:|#)", href_stripped, re.I):
        continue
    # Strip query/fragment if any, and leading slash
    rel = href_stripped.split("#", 1)[0].split("?", 1)[0].lstrip("/")
    if not rel.lower().endswith(".html"):
        continue
    if rel == "index.html":
        continue
    if rel not in seen:
        seen.add(rel)
        targets.append(rel)

# Normalize a template <nav> by removing id="active"
template_nav = re.sub(r'\s*\bid=["\']active["\']', "", source_nav)
template_nav = re.sub(r'\s+>', '>', template_nav)


def build_nav_for_file(filename: str) -> str:
    """Return the <nav> block with id='active' placed on the link matching filename."""
    link_re = re.compile(
        r'(<a\b)([^>]*\bhref=["\']/?' + re.escape(filename) + r'(?:[?#][^"\']*)?["\'])([^>]*)(>)',
        re.I,
    )

    def repl(m: re.Match) -> str:
        prefix, href_part, suffix, close = m.groups()
        attrs = href_part + suffix
        if re.search(r'\bid=["\'][^"\']*["\']', attrs, re.I):
            attrs = re.sub(r'\bid=["\'][^"\']*["\']', 'id="active"', attrs, count=1, flags=re.I)
        else:
            attrs = attrs + ' id="active"'
        return f"{prefix}{attrs}{close}"

    updated_nav, count = link_re.subn(repl, template_nav, count=1)
    if count == 0:
        print(f"Warning: could not find link for {filename} in template nav", file=sys.stderr)
    return updated_nav


for target in targets:
    target_path = os.path.join(root_dir, target)
    if not os.path.isfile(target_path):
        print(f"Warning: {target} not found, skipping", file=sys.stderr)
        continue

    with open(target_path, "r", encoding="utf-8") as fh:
        content = fh.read()

    if not nav_pattern.search(content):
        print(f"Error: <nav id=\"navigation-bar\">...</nav> not found in {target}", file=sys.stderr)
        sys.exit(1)

    new_nav = build_nav_for_file(target)
    new_content = nav_pattern.sub(lambda _: new_nav, content, count=1)

    if new_content != content:
        with open(target_path, "w", encoding="utf-8") as fh:
            fh.write(new_content)
        print(f"Updated: {target}")
    else:
        print(f"Unchanged: {target}")
EOF
