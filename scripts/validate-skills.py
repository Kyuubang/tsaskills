#!/usr/bin/env python3
"""Lint every skills/*/SKILL.md against the Agent Skills format and this repo's rules."""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
MAX_WORDS = 500
errors = []


def err(skill, msg):
    errors.append(f"{skill}: {msg}")


skills = sorted(p for p in (ROOT / "skills").iterdir() if p.is_dir())
if not skills:
    errors.append("no skills found")

for d in skills:
    md = d / "SKILL.md"
    if not md.exists():
        err(d.name, "missing SKILL.md")
        continue
    text = md.read_text(encoding="utf-8")
    m = re.match(r"---\n(.*?)\n---\n(.*)", text, re.S)
    if not m:
        err(d.name, "missing YAML frontmatter")
        continue
    front = dict(re.findall(r"^(\w+):\s*(.+)$", m.group(1), re.M))
    if front.get("name") != d.name:
        err(d.name, f"name '{front.get('name')}' must equal directory name")
    if not re.fullmatch(r"[a-z0-9-]+", d.name):
        err(d.name, "directory name must be lowercase letters, digits, hyphens")
    desc = front.get("description", "")
    if not desc.startswith("Use when"):
        err(d.name, "description must start with 'Use when'")
    if len(desc) > 1024:
        err(d.name, "description over 1024 characters")
    words = len(m.group(2).split())
    if words > MAX_WORDS:
        err(d.name, f"body is {words} words (max {MAX_WORDS}): move detail to references/")
    for ref in set(re.findall(r"`((?:references|scripts)/[\w./-]+)`", text)):
        if not (d / ref).exists():
            err(d.name, f"references missing file {ref}")

if errors:
    print("\n".join(errors), file=sys.stderr)
    sys.exit(1)
print(f"{len(skills)} skills OK")
