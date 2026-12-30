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
    if path.suffix not in {".m", ".mm", ".x", ".h", ".md", ".yml", ".sh", ".py", ".txt", ".toml", ".json"}:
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

# plugins/ catalog packages must match the CDData catalog exactly.
# The three denied .js files are parallel-commit files, preserved
# untouched and not wired into Cordz; they are exempt from every scan
# below and are the only non-catalog entries allowed in plugins/.
DENIED_JS = {"better-youtube-embeds.js", "fake-nitro.js", "spotify-crack.js"}
tier_two_at = data.index("tierTwoMods") if "tierTwoMods" in data else len(data)
full_catalog = {}
for m in re.finditer(
    r'@"id": @"([a-z0-9-]+)", @"status": @"(implemented|coming)", @"name": @"([^"]+)"',
    data,
):
    full_catalog[m.group(1)] = {
        "status": m.group(2),
        "name": m.group(3),
        "tier": 2 if m.start() > tier_two_at else 1,
    }
plugins_dir = ROOT / "plugins"
if not plugins_dir.is_dir():
    errors.append("plugins/ missing (run scripts/generate-plugins.py)")
else:
    entries = {p.name for p in plugins_dir.iterdir()}
    folders = {p.name for p in plugins_dir.iterdir() if p.is_dir()}
    if folders != set(full_catalog):
        errors.append(
            "plugins/ folders != catalog ids "
            f"(missing {sorted(set(full_catalog) - folders)}, "
            f"extra {sorted(folders - set(full_catalog))})"
        )
    allowed_files = {"README.md", "index.json"} | DENIED_JS
    extra_files = {e for e in entries - folders if e not in allowed_files}
    if extra_files:
        errors.append(f"plugins/: unexpected files {sorted(extra_files)}")
    for mid, info in sorted(full_catalog.items()):
        manifest = read(f"plugins/{mid}/manifest.toml")
        readme = read(f"plugins/{mid}/README.md")
        if not manifest or not readme:
            errors.append(f"plugins/{mid}: missing manifest.toml or README.md")
            continue
        for field, want in [
            ("id", mid),
            ("name", info["name"]),
            ("status", info["status"]),
            ("version", version),
        ]:
            if f'{field} = "{want}"' not in manifest:
                errors.append(f"plugins/{mid}/manifest.toml: {field} != {want}")
        if f"tier = {info['tier']}" not in manifest:
            errors.append(f"plugins/{mid}/manifest.toml: tier != {info['tier']}")
        if f"# {info['name']}" not in readme:
            errors.append(f"plugins/{mid}/README.md: title != {info['name']}")
    index_text = read("plugins/index.json")
    try:
        import json as _json

        index = _json.loads(index_text)
        indexed = {p["id"]: p for p in index.get("plugins", [])}
        if index.get("count") != len(full_catalog) or set(indexed) != set(full_catalog):
            errors.append("plugins/index.json: count/ids != catalog")
        for mid, info in full_catalog.items():
            entry = indexed.get(mid, {})
            if (entry.get("name"), entry.get("tier"), entry.get("status")) != (
                info["name"],
                info["tier"],
                info["status"],
            ):
                errors.append(f"plugins/index.json: {mid} name/tier/status mismatch")
    except Exception as exc:  # noqa: BLE001 - report, do not crash checks
        errors.append(f"plugins/index.json: unparseable ({exc})")
    if "astral-compat" not in read("plugins/README.md"):
        errors.append("plugins/README.md does not link docs/astral-compat.md")
    for path in sorted(plugins_dir.rglob("*")):
        if path.is_dir() or path.name in DENIED_JS:
            continue
        if path.suffix not in {".md", ".toml", ".json"}:
            errors.append(f"{path.relative_to(ROOT)}: unexpected file in plugins/")
            continue
        text = path.read_text(errors="ignore")
        if EMOJI.search(text):
            errors.append(f"{path.relative_to(ROOT)}: emoji found (SF Symbols only)")
        for i, line in enumerate(text.splitlines(), 1):
            if BANNED.search(line) and not BANNED_OK.search(line):
                errors.append(
                    f"{path.relative_to(ROOT)}:{i}: banned feature wording: "
                    f"{line.strip()[:80]}"
                )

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
