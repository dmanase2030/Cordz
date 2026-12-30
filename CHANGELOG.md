# Changelog

## 1.0.0-beta.1

First Cordz beta, clean-built from Dieu's approved mockup.

- Settings-sheet menu: Cordz category (Cordz, Plugins, Design, Updates)
  above Discord's Account Settings rows. Shake anywhere to open; a Cordz
  pill pins over Settings-like surfaces. No store screen.
- Plugins: 55 Tier 1 mod cards with search, authors, version chips,
  toggles and gear settings. 13 implemented with defensive apply paths
  (CharacterCounter, ClearURLs, AnonymiseFileNames, NoReplyMention,
  SilentMessageToggle, TextReplace, SendTimestamps, NoPendingCount,
  NoTypingAnimation, ClientTheme, LoadingQuotes, PictureInPicture,
  CustomCommands); 42 honestly marked Coming in a later beta.
- Design: Themes / Icons / Emoji / Fonts chips; six themes including
  Cordz Pink with Apply / Applied; packs marked coming.
- Updates: version + What's New replay; What's New shows on first load
  of every version.
- Cordz page: safe mode, Diagnostics with counters + Copy diagnostics,
  astral plugin import, About/credits, reset.
- Astral plugin support v1: zip/folder import with exact failure reasons,
  manifest.toml parsing, permission sheet, sandboxed Pluto 0.14.0 runtime
  (fetched pinned + checksummed in CI), clean-room astral.* shim,
  unsupported APIs named in Diagnostics, premium-bypass/ad-blocking
  plugins blocked at import.
- Staged launch + crash-loop safe mode; every mod defaults OFF.
- CircleCI: checks on every push; ipa_url pipeline parameter builds
  cordz-1.0.0-beta.1.ipa on a Mac job for ESign signing.
