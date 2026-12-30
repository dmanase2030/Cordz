// better-youtube-embeds.js
// Language: JavaScript
// Runtime: BetterDiscord (Vencord compatible)
// Target: YouTube embed player - block ads, force HD quality

module.exports = class BetterYouTubeEmbeds {
    constructor() { this.name = "BetterYouTubeEmbeds"; }

    start() {
        this._observer = new MutationObserver(() => this._patchIframes());
        this._observer.observe(document.body, { childList: true, subtree: true });
        this._patchIframes();
        this._patchPlayer();
    }

    _patchIframes() {
        document.querySelectorAll("iframe[src*='youtube.com/embed']").forEach(iframe => {
            if (iframe.dataset.bybPatched) return;
            const url = new URL(iframe.src);
            url.searchParams.set("rel", "0");
            url.searchParams.set("modestbranding", "1");
            url.searchParams.set("showinfo", "0");
            url.searchParams.set("iv_load_policy", "3");
            iframe.src = url.toString();
            iframe.dataset.bybPatched = "1";
        });
    }

    _patchPlayer() {
        if (!window.YT) {
            this._ytInterval = setInterval(() => {
                if (window.YT) {
                    clearInterval(this._ytInterval);
                    this._patchPlayer();
                }
            }, 500);
            return;
        }
        const self = this;
        const origPlayer = window.YT.Player;
        if (!origPlayer) return;
        window.YT.Player = function (...args) {
            const player = new origPlayer(...args);
            const origPlay = player.playVideo;
            player.playVideo = function () {
                try { player.setPlaybackQuality("hd1080"); } catch (e) {}
                return origPlay.apply(this, arguments);
            };
            const origload = player.loadVideoById;
            if (origload) {
                player.loadVideoById = function (id, start) {
                    return origload.call(this, id, start || 0);
                };
            }
            return player;
        };
        window.YT.Player.prototype = origPlayer.prototype;
        this._origPlayer = origPlayer;
    }

    stop() {
        if (this._observer) this._observer.disconnect();
        if (this._ytInterval) clearInterval(this._ytInterval);
        if (this._origPlayer) window.YT.Player = this._origPlayer;
        document.querySelectorAll("iframe[data-byb-patched]").forEach(i => delete i.dataset.bybPatched);
    }
};
