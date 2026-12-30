#!/usr/bin/env python3
"""Cordz static checks. Run locally (make checks) and in CI on every push.

These are static checks only: they do not prove the tweak compiles or runs.
Compile/device proof is Dieu's CircleCI build + ESign install + screenshot.
"""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
errors = []


def read(rel):
    p = ROOT / rel
    return p.read_text() if p.exists() else ""


version = read("version.txt").strip()
settings = read("tweak/Sources/CDSettings.m")
m = re.search(r'CDVersion = @"([^"]+)"', settings)
if not m or m.group(1) != version:
    errors.append(f"CDVersion {m.group(1) if m else 'missing'} != version.txt {version}")
if f"## {version}" not in read("CHANGELOG.md"):
    errors.append(f"CHANGELOG.md has no '## {version}' entry")
if f'@"{version}"' not in settings:
    errors.append(f"CDSettings.m changelog has no entry for {version}")
if f"cordz-{version}.ipa" not in read("README.md"):
    errors.append(f"README.md does not name cordz-{version}.ipa")

plist = read("tweak/Cordz.plist")
if "com.hammerandchisel.discord" not in plist:
    errors.append("tweak/Cordz.plist is missing com.hammerandchisel.discord")

# Stale version strings anywhere except the changelog history.
for path in sorted(ROOT.rglob("*")):
    if path.is_dir() or "vendor" in path.parts or ".git" in path.parts:
        continue
    if path.suffix not in {".m", ".mm", ".x", ".h", ".md", ".yml", ".sh", ".py", ".txt"}:
        continue
    if path.name in {"CHANGELOG.md", "checks.py"}:
        continue
    text = path.read_text(errors="ignore")
    if path.name == "CDSettings.m":
        # What's New history entries keep their own version keys.
        text = re.sub(r'@"1\.0\.0-beta\.\d+"\s*:', "", text)
    for found in re.findall(r"1\.0\.0-beta\.\d+", text):
        if found != version:
            errors.append(f"{path.relative_to(ROOT)}: stale version {found}")

EMOJI = re.compile(
    "[\U0001F300-\U0001FAFF\u2600-\u27BF\uFE0F]"
)
BANNED = re.compile(r"marketplace|fake[- ]?nitro|adblock|spotifycrack", re.I)
BANNED_OK = re.compile(r"block|exclud|never|no |not |without|refus", re.I)

sources = sorted((ROOT / "tweak/Sources").glob("*.[mhx]")) + sorted(
    (ROOT / "tweak/Sources").glob("*.mm")
)
for src in sources:
    text = src.read_text()
    # Balanced delimiters, ignoring string/char literals and comments.
    stripped = re.sub(r'@"(?:\\.|[^"\\])*"', '""', text)
    stripped = re.sub(r'"(?:\\.|[^"\\])*"', '""', stripped)
    stripped = re.sub(r"//[^\n]*", "", stripped)
    stripped = re.sub(r"/\*.*?\*/", "", stripped, flags=re.S)
    for open_c, close_c in [("{", "}"), ("(", ")"), ("[", "]")]:
        if stripped.count(open_c) != stripped.count(close_c):
            errors.append(f"{src.name}: unbalanced {open_c}{close_c}")
    if EMOJI.search(text):
        errors.append(f"{src.name}: emoji found (SF Symbols only)")
    for i, line in enumerate(text.splitlines(), 1):
        if BANNED.search(line) and not BANNED_OK.search(line):
            errors.append(f"{src.name}:{i}: banned feature wording: {line.strip()[:80]}")

# Settings-key audit: every catalog mod id must be wired or honestly marked.
data = read("tweak/Sources/CDData.m")
features = read("tweak/Sources/CDFeatures.m") + read("tweak/Sources/CDMods.m") + read("tweak/Sources/CDModsUI.m")
catalog = re.findall(r'@"id": @"([a-z0-9-]+)", @"status": @"(implemented|coming)"', data)
if not catalog:
    errors.append("CDData.m: no catalog entries parsed")
implemented = {mid for mid, status in catalog if status == "implemented"}
for mid in sorted(implemented):
    if f'@"{mid}"' not in features:
        errors.append(f"mod {mid} marked implemented but absent from feature sources")
ids = [mid for mid, _ in catalog]
if len(ids) != len(set(ids)):
    errors.append("CDData.m: duplicate mod ids")

for script in sorted((ROOT / "scripts").glob("*.sh")):
    text = script.read_text()
    if "tokify" in text.lower():
        errors.append(f"{script.name}: leftover Tokify branding")

if "astral-compat" not in read("README.md"):
    errors.append("README.md does not link docs/astral-compat.md")
if not (ROOT / "docs" / "astral-compat.md").exists():
    errors.append("docs/astral-compat.md missing (run scripts/astral_coverage.py)")

if errors:
    print("\n".join(errors))
    sys.exit(1)
coming = len(catalog) - len(implemented)
print(
    f"Cordz {version}: checks passed "
    f"({len(catalog)} mods: {len(implemented)} implemented, {coming} coming)"
)
