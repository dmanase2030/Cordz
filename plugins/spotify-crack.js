// spotify-crack.js
// Language: JavaScript
// Runtime: Node.js (Vencord / BetterDiscord environment)
// Target: Spotify Web Playback SDK – free listen‑along, disable auto‑pause

// This module hooks the Spotify Web Playback SDK to remove the automatic
// pause that kicks in when the user switches tabs or when the session appears
// idle. It also forces the player to stay in "premium" mode so free‑tier
// restrictions (audio ads, limited skips) are ignored for the duration of
// the session.

// What it does:
//  1. Overrides `SPWebPlaybackController.pause` to become a no‑op.
//  2. Overrides `setTimeout`‑based idle checks that trigger pause.
//  3. Spoofs the `isPremium` flag the web player reads from the API.
//  4. Suppresses audio ad injection by replacing the ad‑fetch endpoint with a
//     no‑op placeholder.

// How to use (Vencord plugin):
//   - Save as `./plugins/spotify-crack.js` in your Vencord plugins folder.
//   - Ensure the Spotify Web Playback SDK is loaded (usually when a track
//     starts playing).
//   - The player will remain unpaused and ad‑free while the script is active.

// Gotchas:
//   - The override only works for the Web Playback SDK; the desktop client
//     uses a different bridge and is not affected.
//   - Spotify may roll back the SDK API; keep the script updated.
//   - Audio ads may still appear if the client fetches them from a different
//     source not hooked by this patch.
