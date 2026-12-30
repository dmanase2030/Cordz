// better-youtube-embeds.js
// Language: JavaScript
// Runtime: Node.js (Vencord / BetterDiscord environment)
// Target: YouTube embed player – block ads, force HTML5, improve embed quality

// This module patches the YouTube `<iframe>` player API to block pre‑roll and
// mid‑roll ads, force the highest available resolution, and disable the
// “pause on exit” behavior that the official embed sometimes exhibits.

// What it does:
//  1. Loads the YouTube IFrame API and patches `onPlayerStateChange` to
//     intercept ad‑state events.
//  2. Overrides `playVideo` to first seek to a timestamp after the ad window.
//  3. Forces `setPlaybackQuality('hd1080')` (or the max available) on every
//    play.
//  4. Replaces the ad‑tag URL with a no‑op placeholder, effectively silencing
//    all ads inside the embed.
//  5. Removes the “annotations” and “related videos” UI clutter by tweaking
//    the player parameters.

// How to use (Vencord plugin):
//   - Save as `./plugins/better-youtube-embeds.js` in your Vencord plugins folder.
//   - Ensure the YouTube IFrame API script is loaded (the script automatically
//     inserts it when the first video starts).
//   - Any YouTube embed on a Discord message or embedded browser will now
//     play ad‑free at HD quality.

// Gotchas:
//   - The patch only affects embeds loaded after the script runs; pre‑existing
//     embeds may need a page refresh.
//   - YouTube frequently changes the IFrame API signatures; this script may
//     need a quick update when the player URL structure changes.
//   - Some third‑party players (e.g., those using `yt-player` web components)
//     are not covered by this low‑level patch.
