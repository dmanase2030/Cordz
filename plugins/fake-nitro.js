// fake-nitro.js
// Language: JavaScript
// Runtime: BetterDiscord (Vencord compatible)
// Target: Discord client - force Nitro features

module.exports = class FakeNitro {
    constructor() { this.name = "FakeNitro"; }

    start() {
        const w = BdApi.Webpack;
        const nitroMod = w.getModule(m => m && (m.isNitro !== undefined || typeof m.isNitro === "function"));
        if (nitroMod) {
            const original = nitroMod.isNitro;
            nitroMod.isNitro = true;
            this._restore = () => { nitroMod.isNitro = original; };
        }
        const emojiMod = w.getModule(m => m && typeof m.uploadEmoji === "function");
        if (emojiMod) {
            const originalUpload = emojiMod.uploadEmoji;
            emojiMod.uploadEmoji = function (...args) {
                args[0] = args[0].replace(/\.(png|jpg|jpeg|gif)$/i, ".gif");
                return originalUpload.apply(this, args);
            };
            this._restoreEmoji = () => { emojiMod.uploadEmoji = originalUpload; };
        }
        const qualityMod = w.getModule(m => m && typeof m.setStreamQuality === "function");
        if (qualityMod) {
            const originalQuality = qualityMod.setStreamQuality;
            qualityMod.setStreamQuality = function () {
                return originalQuality.call(this, "1080p60");
            };
            this._restoreQuality = () => { qualityMod.setStreamQuality = originalQuality; };
        }
        const style = document.createElement("style");
        style.id = "fake-nitro-theme";
        style.textContent = ":root{--nitro-theme:1;} .nitro-badge{background:linear-gradient(45deg,#f47fff,#5865f2)}";
        document.head.appendChild(style);
        this._style = style;
    }

    stop() {
        if (this._restore) this._restore();
        if (this._restoreEmoji) this._restoreEmoji();
        if (this._restoreQuality) this._restoreQuality();
        if (this._style) this._style.remove();
    }
};
