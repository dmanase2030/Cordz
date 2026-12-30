# Cordz

Make Discord yours. A clean-built iOS mod menu for Discord, by Dieu.

Cordz opens as a Settings sheet with a **Cordz** category at the top —
**Cordz, Plugins, Design, Updates** — above Discord's own Account Settings
rows, exactly like the approved mockup. Shake your phone anywhere in
Discord to open it; when a Settings-like surface is on screen Cordz also
pins a Cordz pill over it.

Current version: **1.0.0-beta.1** (first beta, static-checked only — see
"Honest status" below).

## What is in beta 1

- **Plugins**: 55 Tier 1 mod cards (search, author, version chip, toggle,
  gear where a mod has settings). 13 have a real defensive apply path in
  beta 1; the other 42 are honestly marked **Coming in a later beta** with
  the toggle disabled. No dead toggles pretending to work.
- **Design**: Themes / Icons / Emoji / Fonts chips. Six themes including
  **Cordz Pink** apply immediately with Apply / Applied; icon, emoji and
  font packs arrive in a later beta and say so in-menu.
- **Updates**: version, What's New replay. Every new version shows its
  What's New sheet on first load.
- **Cordz**: safe mode status + force toggle, Diagnostics with counters
  and Copy diagnostics, astral plugin import, About and credits, reset.
- **Astral plugin support**: import an astral plugin `.zip` or folder from
  Files. Cordz parses `manifest.toml`, shows the declared permissions and
  network hosts before enabling, runs the plugin sandboxed on Pluto
  0.14.0 (MIT, fetched pinned + checksummed in CI, never vendored), and
  implements the common `astral.*` APIs itself: `settings`, `ui.toast`,
  `ui.dialog`, `ui.message_action`, `time.after/every`, `json`, `storage`,
  `log`, `net.fetch` (manifest hosts only), plus `discord.me/fetch` and
  gateway events recorded as unsupported in Diagnostics until Cordz has an
  account path. Unsupported API calls are named in Diagnostics, never
  silent. There is no store/marketplace screen, by design.

### Tier 1 mods working in beta 1 (13)

CharacterCounter, ClearURLs, AnonymiseFileNames, NoReplyMention,
SilentMessageToggle, TextReplace, SendTimestamps, NoPendingCount,
NoTypingAnimation, ClientTheme, LoadingQuotes, PictureInPicture,
CustomCommands.

Outgoing-message mods hook Discord API message sends defensively and
no-op when the surface is absent. Everything defaults OFF.

### Coming in a later beta (42)

PreviewMessage, Translate, MentionAvatars, TypingTweaks, WhoReacted,
BlurNSFW, NoBlockedMessages, ForceOwnerCrown, RoleColorEverywhere,
ShowMeYourName, IrcColors, ReplyTimestamp, MessageLatency,
FavoriteEmojiFirst, GifPaste, StickerPaste, BetterGifPicker,
CopyEmojiMarkdown, ViewIcons, VoiceDownload, CallTimer, MemberCount,
ServerInfo, PermissionsViewer, ShowTimeoutDuration, PlatformIndicators,
UserVoiceShow, TypingIndicator, OnePingPerDM, RelationshipNotifier,
UserMessagesPronouns, ReviewDB, Dearrow, HideMedia, RevealAllSpoilers,
UnsuppressEmbeds, ValidUser, ValidReply, JumpToTop, PinDMs,
KeepCurrentChannel, NewGuildSettings.

These need Discord UI-node or gateway hooks Cordz does not have yet.
Tier 2 ideas (MessageLogger, CustomRPC, SpotifyControls, NoTrack, ...)
come after Tier 1 proves stable on device.

## What Cordz will never do

No fake Nitro, no ad blocking, no premium spoofing or paywall removal —
in Cordz's own mods or in imported astral plugins (blocked at import).
Cordz is not a fork of astral and copies no astral or Vencord code; mod
ideas are inspired by Vencord's public plugin catalog and astral's public
plugin format, implemented originally, with credit here.

## Build (Dieu's route)

1. CircleCI > Cordz > **Trigger Pipeline** on branch `main` (a fresh
   trigger, not Rerun).
2. Add parameter `ipa_url` = direct link to your decrypted Discord IPA.
   Optional `bundle_id` bakes in your certificate's App ID.
3. Download `cordz-1.0.0-beta.1.ipa` from the `build-ipa` job's Artifacts
   (`cordz-ipa/`), sign with ESign, install over Discord.
4. Open Discord: What's New should show, shake opens Cordz. Screenshot
   the menu and Cordz > Diagnostics and send both back.

No `ipa_url` = checks only (static checks on Linux, no Mac credits).
Local: `make build IPA=path/to/discord.ipa`, `make package` for a plain
.deb, `make checks` for static checks. `CORDZ_NO_PLUTO=1` builds without
the Pluto runtime if the interpreter subset ever blocks a build; plugin
import and Diagnostics still work and plugins report the runtime as
unavailable.

## Honest status

Beta 1 is **static-checked only**: balanced delimiters, no-emoji scan,
banned-feature scan, settings-key audit, version consistency, shell and
YAML validity. It has not been compiled or run on a device yet. The first
CircleCI build and Dieu's ESign install + screenshot are the real proof.
If Discord crashes on launch, safe mode pauses hooks next launch and only
the menu loads — shake to open Cordz and copy Diagnostics.

## Credits

- Mod ideas: Vencord's plugin catalog (feature names/descriptions as
  inspiration; original Cordz implementations).
- Plugin format: astral's public manifest/permission model; compatibility
  layer is clean-room Cordz code.
- Pluto runtime: PlutoLang/Pluto, MIT license.
- Menu layout: Dieu's approved Cordz mockup.
