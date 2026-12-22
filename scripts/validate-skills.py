#!/usr/bin/env python3
"""Check every skill in this repository against Anthropic's SKILL.md rules and this repo's conventions.

Usage:
    python3 scripts/validate-skills.py [repo-root]

Exits 0 when there are no errors (warnings are allowed), 1 when any check fails.
Needs Python 3.9+ and PyYAML (`pip install pyyaml`). Reads files only; changes nothing.

Rules come from Anthropic's skill authoring best practices and the Claude Code skills
and plugin marketplace docs (read 15 December 2026):
  - name: required here, at most 64 characters, lowercase letters, digits and hyphens,
    no XML tags, must not contain the reserved words "anthropic" or "claude".
  - description: required, non-empty, at most 1,024 characters, no XML tags,
    says what the skill does and when to use it.
  - SKILL.md body under 500 lines; reference files over 100 lines start with a contents list.
Repo conventions on top: the folder name equals `name`, every skill has a SOURCES.md,
every skill is listed in .claude-plugin/marketplace.json, scripts are executable and have
a shebang, relative links resolve, and no text file holds something shaped like a secret.
"""

from __future__ import annotations

import json
import os
import re
import sys
from pathlib import Path

try:
    import yaml
except ImportError:  # pragma: no cover - message for people running it locally
    sys.exit("PyYAML is missing. Install it with: python3 -m pip install pyyaml")

# Anthropic's limits for SKILL.md frontmatter.
NAME_MAX = 64
DESCRIPTION_MAX = 1024
# Anthropic recommends keeping the SKILL.md body under 500 lines.
BODY_MAX_LINES = 500
# Anthropic asks for a table of contents in reference files longer than 100 lines.
TOC_MIN_LINES = 100
# How far into a long reference file the contents heading may start.
TOC_SEARCH_LINES = 25

NAME_RE = re.compile(r"^[a-z0-9]+(?:-[a-z0-9]+)*$")
XML_TAG_RE = re.compile(r"<\s*/?\s*[A-Za-z][^>]*>")
RESERVED_WORDS = ("anthropic", "claude")
# Frontmatter keys documented for Claude Code skills, plus the open Agent Skills spec.
KNOWN_KEYS = {
    "name", "description", "when_to_use", "argument-hint", "arguments",
    "disable-model-invocation", "user-invocable", "allowed-tools", "disallowed-tools",
    "model", "effort", "context", "agent", "background", "hooks", "paths", "shell",
    "metadata", "license", "compatibility",
}
TOC_RE = re.compile(r"^#{1,3}\s*(contents|table of contents)\s*$", re.I | re.M)
LINK_RE = re.compile(r"\]\(([^)\s]+)\)")
FENCE_RE = re.compile(r"^(```|~~~).*?^\1", re.S | re.M)
INLINE_CODE_RE = re.compile(r"`[^`\n]*`")
# Shapes of real credentials. A match is reported, never printed in full.
SECRET_PATTERNS = {
    "AWS access key id": re.compile(r"\bAKIA[0-9A-Z]{16}\b"),
    "GitHub token": re.compile(r"\bgh[pousr]_[A-Za-z0-9]{36,}\b"),
    "Slack token": re.compile(r"\bxox[abprs]-[A-Za-z0-9-]{10,}\b"),
    "Stripe live key": re.compile(r"\b[sr]k_live_[A-Za-z0-9]{20,}\b"),
    "Anthropic API key": re.compile(r"\bsk-ant-[A-Za-z0-9_-]{20,}\b"),
    "OpenAI API key": re.compile(r"\bsk-(?:proj-)?[A-Za-z0-9]{32,}\b"),
    "Google API key": re.compile(r"\bAIza[0-9A-Za-z_-]{35}\b"),
    "private key block": re.compile(r"-----BEGIN (?:RSA |EC |OPENSSH |DSA )?PRIVATE KEY-----"),
}
TEXT_SUFFIXES = {".md", ".sh", ".py", ".js", ".ts", ".json", ".yml", ".yaml", ".toml", ".txt"}
SKIP_DIRS = {".git", "node_modules", ".venv", "venv", "__pycache__"}


class Report:
    def __init__(self) -> None:
        self.errors: list[str] = []
        self.warnings: list[str] = []

    def error(self, path: Path | str, msg: str) -> None:
        self.errors.append(f"ERROR {path}: {msg}")

    def warn(self, path: Path | str, msg: str) -> None:
        self.warnings.append(f"warn  {path}: {msg}")


def split_frontmatter(text: str) -> tuple[str | None, str]:
    """Return (frontmatter, body). Frontmatter must open on line 1 with ---."""
    if not text.startswith("---\n"):
        return None, text
    end = text.find("\n---", 4)
    if end == -1:
        return None, text
    after = text.find("\n", end + 4)
    body = text[after + 1:] if after != -1 else ""
    return text[4:end], body


def check_skill(skill_md: Path, root: Path, rep: Report) -> str | None:
    rel = skill_md.relative_to(root)
    folder = skill_md.parent
    text = skill_md.read_text(encoding="utf-8")
    fm_text, body = split_frontmatter(text)
    if fm_text is None:
        rep.error(rel, "no YAML frontmatter: the file must start with '---' and close it with '---'")
        return None
    try:
        fm = yaml.safe_load(fm_text)
    except yaml.YAMLError as exc:
        rep.error(rel, f"frontmatter is not valid YAML: {exc}".replace("\n", " "))
        return None
    if not isinstance(fm, dict):
        rep.error(rel, "frontmatter must be a mapping of keys to values")
        return None

    name = fm.get("name")
    if not isinstance(name, str) or not name:
        rep.error(rel, "name is missing")
    else:
        if len(name) > NAME_MAX:
            rep.error(rel, f"name is {len(name)} characters; the limit is {NAME_MAX}")
        if not NAME_RE.match(name):
            rep.error(rel, f"name '{name}' must be lowercase letters, digits and single hyphens")
        for word in RESERVED_WORDS:
            if word in name:
                rep.error(rel, f"name '{name}' contains the reserved word '{word}'")
        if name != folder.name:
            rep.error(rel, f"name '{name}' does not match its folder '{folder.name}'")

    desc = fm.get("description")
    if not isinstance(desc, str) or not desc.strip():
        rep.error(rel, "description is missing or empty")
    else:
        if len(desc) > DESCRIPTION_MAX:
            rep.error(rel, f"description is {len(desc)} characters; the limit is {DESCRIPTION_MAX}")
        if XML_TAG_RE.search(desc):
            rep.error(rel, "description contains an XML or HTML tag")
        if not re.search(r"\buse (it |this skill )?(when|whenever|for|before|after)\b", desc, re.I):
            rep.warn(rel, "description doesn't say when to use the skill (for example 'Use when ...')")

    for key in fm:
        if key not in KNOWN_KEYS:
            rep.warn(rel, f"frontmatter key '{key}' isn't a documented skill field and will be ignored"
                          + (" (there is no 'triggers' field; put trigger phrases in the description)"
                             if key == "triggers" else ""))

    body_lines = body.count("\n")
    if body_lines >= BODY_MAX_LINES:
        rep.error(rel, f"body is {body_lines} lines; keep it under {BODY_MAX_LINES} and move detail to references/")

    if not (folder / "SOURCES.md").is_file():
        rep.error(rel, "SOURCES.md is missing next to SKILL.md (this repo credits every source)")

    refs = folder / "references"
    if refs.is_dir():
        for ref in sorted(refs.rglob("*.md")):
            if ref.parent != refs:
                rep.warn(ref.relative_to(root), "nested reference folder; keep references one level deep")
            lines = ref.read_text(encoding="utf-8").splitlines()
            if len(lines) > TOC_MIN_LINES and not TOC_RE.search("\n".join(lines[:TOC_SEARCH_LINES])):
                rep.error(ref.relative_to(root),
                          f"{len(lines)} lines with no '## Contents' list near the top")

    scripts = folder / "scripts"
    if scripts.is_dir():
        for script in sorted(p for p in scripts.rglob("*") if p.is_file()):
            srel = script.relative_to(root)
            if script.suffix in {".sh", ".py", ".js", ".mjs", ".ts", ".rb"} or not script.suffix:
                first = script.read_text(encoding="utf-8", errors="replace").split("\n", 1)[0]
                if not first.startswith("#!"):
                    rep.error(srel, "script has no shebang line")
                if not os.access(script, os.X_OK):
                    rep.error(srel, "script is not executable (git update-index --chmod=+x)")
    return str(folder.relative_to(root))


def check_agent(path: Path, root: Path, rep: Report) -> str:
    """Check one agents/*.md file and return its path relative to the repo root."""
    rel = path.relative_to(root)
    fm_text, body = split_frontmatter(path.read_text(encoding="utf-8"))
    if fm_text is None:
        rep.error(rel, "no YAML frontmatter: the file must start with '---' and close it with '---'")
        return str(rel)
    try:
        fm = yaml.safe_load(fm_text)
    except yaml.YAMLError as exc:
        rep.error(rel, f"frontmatter is not valid YAML: {exc}".replace("\n", " "))
        return str(rel)
    if not isinstance(fm, dict):
        rep.error(rel, "frontmatter must be a mapping of keys to values")
        return str(rel)
    if fm.get("name") != path.stem:
        rep.error(rel, f"name '{fm.get('name')}' does not match its file '{path.stem}'")
    desc = fm.get("description")
    if not isinstance(desc, str) or not desc.strip():
        rep.error(rel, "description is missing or empty")
    if not fm.get("tools"):
        rep.warn(rel, "no tools listed, so the agent inherits every tool")
    if not body.strip():
        rep.error(rel, "the agent has no instructions")
    return str(rel)


def strip_code(text: str) -> str:
    return INLINE_CODE_RE.sub("", FENCE_RE.sub("", text))


def check_links(md: Path, root: Path, rep: Report) -> None:
    text = strip_code(md.read_text(encoding="utf-8"))
    for target in LINK_RE.findall(text):
        if re.match(r"^[a-z][a-z0-9+.-]*:", target, re.I) or target.startswith("#"):
            continue
        path_part = target.split("#", 1)[0]
        if not path_part:
            continue
        resolved = (md.parent / path_part).resolve()
        if not resolved.exists():
            rep.error(md.relative_to(root), f"broken relative link: {target}")


def check_secrets(path: Path, root: Path, rep: Report) -> None:
    text = path.read_text(encoding="utf-8", errors="replace")
    for label, pattern in SECRET_PATTERNS.items():
        for match in pattern.finditer(text):
            line = text.count("\n", 0, match.start()) + 1
            shown = match.group(0)[:6] + "..."
            rep.error(f"{path.relative_to(root)}:{line}", f"looks like a {label} ({shown}); remove it and rotate it")


def check_marketplace(root: Path, skills: set[str], agents: set[str], rep: Report) -> None:
    mp_path = root / ".claude-plugin" / "marketplace.json"
    if not mp_path.is_file():
        rep.error(".claude-plugin/marketplace.json", "missing; it is how people install these skills")
        return
    try:
        mp = json.loads(mp_path.read_text(encoding="utf-8"))
    except json.JSONDecodeError as exc:
        rep.error(".claude-plugin/marketplace.json", f"invalid JSON: {exc}")
        return
    listed: dict[str, str] = {}
    listed_agents: set[str] = set()
    names: set[str] = set()
    for i, plugin in enumerate(mp.get("plugins", [])):
        pname = plugin.get("name", f"plugins[{i}]")
        if pname in names:
            rep.error(".claude-plugin/marketplace.json", f"duplicate plugin name '{pname}'")
        names.add(pname)
        for entry in plugin.get("skills", []):
            path = entry[2:] if entry.startswith("./") else entry
            if not (root / path / "SKILL.md").is_file():
                rep.error(".claude-plugin/marketplace.json", f"plugin '{pname}' lists '{entry}', which has no SKILL.md")
            if path in listed and listed[path] != pname:
                rep.warn(".claude-plugin/marketplace.json",
                         f"'{entry}' is in both '{listed[path]}' and '{pname}'")
            listed.setdefault(path, pname)
        for entry in plugin.get("agents", []):
            path = entry[2:] if entry.startswith("./") else entry
            if not (root / path).is_file():
                rep.error(".claude-plugin/marketplace.json", f"plugin '{pname}' lists agent '{entry}', which doesn't exist")
            listed_agents.add(path)
    for skill in sorted(skills - set(listed)):
        rep.error(".claude-plugin/marketplace.json", f"skill '{skill}' is not listed in any plugin")
    for agent in sorted(agents - listed_agents):
        rep.error(".claude-plugin/marketplace.json", f"agent '{agent}' is not listed in any plugin")


def walk(root: Path):
    for dirpath, dirnames, filenames in os.walk(root):
        dirnames[:] = [d for d in dirnames if d not in SKIP_DIRS]
        for f in filenames:
            yield Path(dirpath) / f


def main() -> int:
    root = Path(sys.argv[1] if len(sys.argv) > 1 else ".").resolve()
    rep = Report()
    skills: set[str] = set()
    agents: set[str] = set()
    files = sorted(walk(root))
    for path in files:
        if path.name == "SKILL.md":
            skill = check_skill(path, root, rep)
            if skill:
                skills.add(skill)
        elif path.name.lower() == "skill.md":
            rep.error(path.relative_to(root), "must be named exactly SKILL.md")
        if path.parent.name == "agents" and path.suffix == ".md" and path.name != "README.md":
            agents.add(check_agent(path, root, rep))
        if path.suffix == ".md":
            check_links(path, root, rep)
        if path.suffix in TEXT_SUFFIXES or path.name in {".gitignore"}:
            check_secrets(path, root, rep)
    check_marketplace(root, skills, agents, rep)

    for line in rep.warnings + rep.errors:
        print(line)
    print(f"\nChecked {len(skills)} skills and {len(agents)} agents: {len(rep.errors)} errors, {len(rep.warnings)} warnings.")
    return 1 if rep.errors else 0


if __name__ == "__main__":
    sys.exit(main())
