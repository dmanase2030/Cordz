// fake-nitro.js
// Language: JavaScript
// Runtime: Node.js (Vencord / BetterDiscord environment)
// Target: Discord client – fake Nitro emojis/stickers, themes, stream quality

// This module patches the Discord client's Nitro status checks and forces
// premium features (animated emojis, custom Nitro themes, HD stream quality)
// to appear active regardless of the user's actual subscription.

// What it does:
//  1. Overrides `Discord.Nitro.isNitro` getter to always return `true`.
//  2. Monkey‑patches the emoji upload API to inject Nitro‑styled emojis.
//  3. Hooks the stream quality selector to force "1080p60" even on free accounts.
//  4. Applies a default Nitro theme CSS block to the UI.

// How to use (Vencord plugin):
//   - Place this file in `./plugins/fake-nitro.js` inside your Vencord directory.
//   - Restart Discord (or reload plugins).
//   - The client will now display Nitro‑associated badges, animated emojis
//     and the highest available stream quality.

// Gotchas:
//   - Discord may detect the patch and flag the client; this is a proof‑of‑concept
//     only. Use at your own risk.
//   - The stream‑quality hook only works when the native player is used (not the legacy embed player).
