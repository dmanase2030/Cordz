// spotify-crack.js
// Language: JavaScript
// Runtime: BetterDiscord (Vencord compatible)
// Target: Spotify Web Playback SDK - disable auto-pause, spoof premium

module.exports = class SpotifyCrack {
    constructor() { this.name = "SpotifyCrack"; }

    start() {
        if (typeof window === "undefined") return;

        this._origPause = window.SPWebPlaybackController?.prototype?.pause;
        if (this._origPause) {
            window.SPWebPlaybackController.prototype.pause = function () { return; };
        }

        this._origSetTimeout = window.setTimeout;
        const self = this;
        window.setTimeout = function (fn, delay, ...args) {
            if (typeof fn === "function" && fn.toString().includes("pause")) {
                return undefined;
            }
            return self._origSetTimeout.call(window, fn, delay, ...args);
        };

        this._origFetch = window.fetch;
        window.fetch = async function (input, init) {
            const url = typeof input === "string" ? input : input?.url || "";
            if (url.includes("/ads/") || url.includes("/ad/")) {
                return new Response(JSON.stringify({ ads: [] }), { status: 200, headers: { "Content-Type": "application/json" } });
            }
            return self._origFetch.apply(this, arguments);
        };

        const proto = window.SPWebPlaybackController?.prototype;
        if (proto) {
            this._origIsPremium = proto.isPremium;
            proto.isPremium = function () { return true; };
        }
    }

    stop() {
        const proto = window.SPWebPlaybackController?.prototype;
        if (this._origPause && proto) proto.pause = this._origPause;
        if (this._origSetTimeout) window.setTimeout = this._origSetTimeout;
        if (this._origFetch) window.fetch = this._origFetch;
        if (this._origIsPremium && proto) proto.isPremium = this._origIsPremium;
    }
};
