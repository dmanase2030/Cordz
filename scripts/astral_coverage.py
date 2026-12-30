#!/usr/bin/env python3
"""Coverage matrix for Cordz's clean-room astral.* shim.

Greps every astral.* call across the astral plugin corpus (read-only
reference clone, text only — never executed) and classifies each API as
implemented / partial / unsupported in Cordz, then predicts per-plugin
load / partial / blocked. Usage:

  python3 scripts/astral_coverage.py [path-to-astral-clone]

Writes docs/astral-compat.md.
"""
import collections
import pathlib
import re
import sys

PARTIAL = {
    "ui.insert", "ui.patch", "ui.node", "ui.composer_button",
    "ui.profile_tab", "ui.picture_in_picture", "ui.privacy_screen",
    "ui.decorate", "ui.style_text", "ui.relabel", "ui.pick_date",
    "ui.web_auth", "ui.sheet_update", "ui.mount", "ui.message_background",
    "ui.media_under", "ui.image_rewrite", "ui.text_transform",
    "ui.style_sheets", "ui.app_background", "ui.composer_dock_size",
    "ui.dismiss_notifications", "ui.cancel_web_auth", "ui.last_message",
    "ui.last_press", "ui.composer_replying", "ui.can_send_staged",
    "discord.stored", "discord.synced_settings",
    "discord.change_synced_settings", "discord.override_setting",
    "discord.clear_setting", "discord.read_state",
    "gateway.send", "gateway.resend_presence", "events.tap",
    "net.intercept", "net.respond", "net.release",
    "messages.layer", "messages.preview",
    "files.pick", "files.release", "files.read_upload",
    "media.picked", "media.offer_pick", "media.on_save",
    "media.set_audio_rate", "image.render",
    "background.keep_alive", "background.push_registered",
    "protobuf.set_bool_path",
}
UNSUPPORTED = {"web.inject"}
REASONS = {
    "ui.insert": "rendered as a Cordz pill, not a Phoenix node",
    "ui.patch": "Phoenix node patching has no public surface",
    "ui.node": "only Cordz insert nodes are visible",
    "ui.composer_button": "pill only",
    "ui.profile_tab": "no profile-tab surface yet",
    "ui.picture_in_picture": "no PiP surface yet",
    "ui.privacy_screen": "no blur-overlay surface yet",
    "ui.decorate": "avatar decoration overlay is partial",
    "ui.style_text": "Phoenix text runs cannot be restyled",
    "ui.relabel": "Phoenix labels are not addressable",
    "ui.pick_date": "returns today",
    "ui.web_auth": "opens browser, no callback capture",
    "discord.stored": "no stored-object database",
    "discord.synced_settings": "protobuf synced settings",
    "discord.change_synced_settings": "protobuf synced settings",
    "discord.override_setting": "stored locally only",
    "discord.clear_setting": "stored locally only",
    "discord.read_state": "read state not observed",
    "gateway.send": "needs a captured gateway socket",
    "gateway.resend_presence": "presence resend is partial",
    "events.tap": "tap ids are Phoenix-internal",
    "net.intercept": "request rewriting is partial",
    "net.respond": "response synthesis is partial",
    "messages.layer": "bubble restyle is partial",
    "messages.preview": "composer preview is partial",
    "files.pick": "document picker flow is partial",
    "media.picked": "picked-media registry is partial",
    "media.offer_pick": "no media picker offer surface",
    "media.on_save": "save interception is partial",
    "media.set_audio_rate": "playback rate is partial",
    "image.render": "node rendering is partial",
    "background.keep_alive": "iOS background limits",
    "background.push_registered": "push registration is partial",
    "protobuf.set_bool_path": "protobuf synced settings",
    "web.inject": "webview script injection is not supported",
}
BLOCKED_WORDS = ("fake-nitro", "fakenitro", "adblock", "ad-block",
                 "youtube-adblock", "premium")


def classify(api):
    if api in UNSUPPORTED:
        return "unsupported"
    if api in PARTIAL:
        return "partial"
    return "implemented"


def main():
    clone = pathlib.Path(sys.argv[1] if len(sys.argv) > 1
                         else "../cordz-research/astral")
    plugins_dir = clone / "packages" / "addons" / "plugins"
    usage = collections.Counter()
    per_plugin = {}
    if plugins_dir.is_dir():
        for plugin in sorted(plugins_dir.iterdir()):
            if not plugin.is_dir():
                continue
            calls = set()
            for lua in plugin.rglob("*.lua"):
                if "tests" in lua.parts:
                    continue
                text = lua.read_text(errors="ignore")
                for match in re.findall(r"astral\.([A-Za-z_][\w]*(?:\.[a-z_]+)?)",
                                        text):
                    usage[match] += 1
                    calls.add(match)
            per_plugin[plugin.name] = calls
    namespaces = collections.defaultdict(list)
    for api in sorted(usage):
        namespaces[api.split(".")[0]].append(api)
    counts = collections.Counter(classify(api) for api in usage)
    lines = [
        "# Astral plugin compatibility (Cordz clean-room shim)",
        "",
        "Cordz is not a fork of astral and copies none of its code. This",
        "matrix inventories every `astral.*` API called across the astral",
        "plugin corpus (grep, text only) and states what Cordz implements",
        "in original code. Unknown APIs degrade to recorded no-ops named",
        "in Diagnostics. Fake-nitro / adblock / premium-bypass plugins are",
        "blocked at import.",
        "",
        f"APIs inventoried: **{len(usage)}** — "
        f"implemented **{counts['implemented']}**, "
        f"partial **{counts['partial']}**, "
        f"unsupported **{counts['unsupported']}**.",
        "",
        "Implemented means a defensive apply path exists (cache-backed",
        "Discord data, API requests cloned from Discord's own traffic",
        "without reading or storing tokens, gateway/message interception",
        "where the socket is capturable, Cordz surfaces for UI). Partial",
        "means the call is accepted and does the closest safe thing, with",
        "the limit named in Diagnostics. Nothing here is device-proven",
        "until a build runs on a phone.",
        "",
    ]
    for namespace in sorted(namespaces):
        lines.append(f"## astral.{namespace}")
        lines.append("")
        lines.append("| API | Calls | Status | Note |")
        lines.append("| --- | ---: | --- | --- |")
        for api in namespaces[namespace]:
            status = classify(api)
            note = REASONS.get(api, "")
            lines.append(f"| `astral.{api}` | {usage[api]} | {status} | {note} |")
        lines.append("")
    load, partial, blocked = [], [], []
    for name, calls in sorted(per_plugin.items()):
        if any(word in name for word in BLOCKED_WORDS):
            blocked.append(name)
        elif any(classify(api) != "implemented" for api in calls):
            partial.append(name)
        else:
            load.append(name)
    lines += [
        "## Per-plugin expectation",
        "",
        f"Of {len(per_plugin)} plugins: **{len(load)} expected to load** "
        f"(only implemented APIs), **{len(partial)} partial** (at least "
        f"one partial/unsupported API), **{len(blocked)} blocked** at "
        "import (fake Nitro / adblock / premium bypass).",
        "",
        "### Expected to load",
        "",
        ", ".join(f"`{name}`" for name in load) or "None.",
        "",
        "### Partial",
        "",
        ", ".join(f"`{name}`" for name in partial) or "None.",
        "",
        "### Blocked",
        "",
        ", ".join(f"`{name}`" for name in blocked) or "None.",
        "",
    ]
    out = pathlib.Path(__file__).resolve().parent.parent / "docs" / \
        "astral-compat.md"
    out.parent.mkdir(exist_ok=True)
    out.write_text("\n".join(lines))
    print(f"{len(usage)} APIs: {dict(counts)}; plugins load={len(load)} "
          f"partial={len(partial)} blocked={len(blocked)} -> {out}")


if __name__ == "__main__":
    main()
