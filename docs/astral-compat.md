# Astral plugin compatibility (Cordz clean-room shim)

Cordz is not a fork of astral and copies none of its code. This
matrix inventories every `astral.*` API called across the astral
plugin corpus (grep, text only) and states what Cordz implements
in original code. Unknown APIs degrade to recorded no-ops named
in Diagnostics. Fake-nitro / adblock / premium-bypass plugins are
blocked at import.

APIs inventoried: **228** — implemented **176**, partial **51**, unsupported **1**.

Implemented means a defensive apply path exists (cache-backed
Discord data, API requests cloned from Discord's own traffic
without reading or storing tokens, gateway/message interception
where the socket is capturable, Cordz surfaces for UI). Partial
means the call is accepted and does the closest safe thing, with
the limit named in Diagnostics. Nothing here is device-proven
until a build runs on a phone.

## astral.Align

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.Align` | 23 | implemented |  |

## astral.BubbleGrouping

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.BubbleGrouping` | 8 | implemented |  |

## astral.ButtonStyle

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.ButtonStyle` | 27 | implemented |  |

## astral.CodeBlock

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.CodeBlock` | 2 | implemented |  |

## astral.Color

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.Color` | 2 | implemented |  |
| `astral.Color.argb` | 1 | implemented |  |
| `astral.Color.from` | 4 | implemented |  |
| `astral.Color.rgb` | 1 | implemented |  |

## astral.Direction

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.Direction` | 5 | implemented |  |

## astral.DispatchType

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.DispatchType` | 142 | implemented |  |

## astral.Event

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.Event` | 53 | implemented |  |

## astral.Fact

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.Fact` | 2 | implemented |  |

## astral.FontWeight

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.FontWeight` | 12 | implemented |  |

## astral.ImageItemType

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.ImageItemType` | 11 | implemented |  |

## astral.InsertNodeType

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.InsertNodeType` | 113 | implemented |  |

## astral.InsertPosition

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.InsertPosition` | 17 | implemented |  |

## astral.Justify

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.Justify` | 16 | implemented |  |

## astral.MessageFlag

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.MessageFlag` | 2 | implemented |  |

## astral.MessageType

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.MessageType` | 1 | implemented |  |

## astral.NamePlacement

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.NamePlacement` | 3 | implemented |  |

## astral.NodeKind

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.NodeKind` | 1 | implemented |  |

## astral.OptionType

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.OptionType` | 6 | implemented |  |

## astral.PatchNodeType

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.PatchNodeType` | 9 | implemented |  |

## astral.Permission

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.Permission` | 9 | implemented |  |

## astral.PickedMediaType

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.PickedMediaType` | 1 | implemented |  |

## astral.Pill

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.Pill` | 7 | implemented |  |

## astral.Relationship

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.Relationship` | 1 | implemented |  |

## astral.ReplyPlacement

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.ReplyPlacement` | 4 | implemented |  |

## astral.Shape

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.Shape` | 4 | implemented |  |

## astral.SheetAlign

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.SheetAlign` | 5 | implemented |  |

## astral.SheetColor

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.SheetColor` | 36 | implemented |  |

## astral.SheetItemType

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.SheetItemType` | 138 | implemented |  |

## astral.Target

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.Target` | 12 | implemented |  |

## astral.TextAlign

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.TextAlign` | 2 | implemented |  |

## astral.TextKind

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.TextKind` | 8 | implemented |  |

## astral.TextStyle

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.TextStyle` | 3 | implemented |  |

## astral.TimePlacement

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.TimePlacement` | 4 | implemented |  |

## astral.async

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.async` | 1 | implemented |  |

## astral.audio

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.audio.stream` | 2 | implemented |  |

## astral.background

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.background.keep_alive` | 3 | partial | iOS background limits |
| `astral.background.push_registered` | 1 | partial | push registration is partial |

## astral.base64

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.base64.decode` | 7 | implemented |  |
| `astral.base64.encode` | 7 | implemented |  |

## astral.cache

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.cache.lookup` | 4 | implemented |  |
| `astral.cache.lru` | 23 | implemented |  |

## astral.class

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.class` | 1 | implemented |  |

## astral.code

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.code.highlight` | 2 | implemented |  |

## astral.commands

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.commands.register` | 6 | implemented |  |
| `astral.commands.unregister` | 2 | implemented |  |

## astral.db

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.db.exec` | 4 | implemented |  |
| `astral.db.query` | 1 | implemented |  |

## astral.discord

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.discord.avatar_url` | 9 | implemented |  |
| `astral.discord.change_synced_settings` | 2 | partial | protobuf synced settings |
| `astral.discord.channel_guild` | 14 | implemented |  |
| `astral.discord.clear_setting` | 3 | partial | stored locally only |
| `astral.discord.emoji` | 5 | implemented |  |
| `astral.discord.emoji_named` | 2 | implemented |  |
| `astral.discord.fetch` | 6 | implemented |  |
| `astral.discord.guild` | 9 | implemented |  |
| `astral.discord.guilds` | 7 | implemented |  |
| `astral.discord.ignored` | 3 | implemented |  |
| `astral.discord.image_url` | 6 | implemented |  |
| `astral.discord.me` | 45 | implemented |  |
| `astral.discord.member` | 6 | implemented |  |
| `astral.discord.mentions_me` | 1 | implemented |  |
| `astral.discord.message` | 10 | implemented |  |
| `astral.discord.muted` | 4 | implemented |  |
| `astral.discord.nickname` | 1 | implemented |  |
| `astral.discord.override_setting` | 3 | partial | stored locally only |
| `astral.discord.permissions` | 9 | implemented |  |
| `astral.discord.raw_message` | 9 | implemented |  |
| `astral.discord.read_state` | 1 | partial | read state not observed |
| `astral.discord.readable` | 1 | implemented |  |
| `astral.discord.relationship` | 4 | implemented |  |
| `astral.discord.request` | 34 | implemented |  |
| `astral.discord.sticker` | 2 | implemented |  |
| `astral.discord.stored` | 4 | partial | no stored-object database |
| `astral.discord.stored_scan` | 8 | implemented |  |
| `astral.discord.synced_settings` | 1 | partial | protobuf synced settings |
| `astral.discord.user` | 14 | implemented |  |

## astral.events

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.events.gateway` | 1 | implemented |  |
| `astral.events.off` | 1 | implemented |  |
| `astral.events.on` | 51 | implemented |  |
| `astral.events.tap` | 1 | partial | tap ids are Phoenix-internal |

## astral.files

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.files.list` | 1 | implemented |  |
| `astral.files.pick` | 3 | partial | document picker flow is partial |
| `astral.files.read` | 1 | implemented |  |
| `astral.files.read_upload` | 1 | partial |  |
| `astral.files.release` | 1 | partial |  |
| `astral.files.remove` | 1 | implemented |  |
| `astral.files.write` | 1 | implemented |  |

## astral.flags

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.flags.any` | 3 | implemented |  |
| `astral.flags.with` | 1 | implemented |  |

## astral.gateway

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.gateway` | 1 | implemented |  |
| `astral.gateway.dispatch` | 13 | implemented |  |
| `astral.gateway.resend_presence` | 4 | partial | presence resend is partial |
| `astral.gateway.send` | 1 | partial | needs a captured gateway socket |

## astral.i18n

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.i18n.compare` | 1 | implemented |  |
| `astral.i18n.date` | 2 | implemented |  |
| `astral.i18n.fold` | 8 | implemented |  |
| `astral.i18n.languages` | 2 | implemented |  |
| `astral.i18n.locale` | 6 | implemented |  |
| `astral.i18n.t` | 94 | implemented |  |

## astral.image

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.image.convert` | 1 | implemented |  |
| `astral.image.measure` | 2 | implemented |  |
| `astral.image.render` | 3 | partial | node rendering is partial |

## astral.json

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.json.array` | 24 | implemented |  |
| `astral.json.decode` | 51 | implemented |  |
| `astral.json.encode` | 27 | implemented |  |

## astral.list

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.list.find` | 2 | implemented |  |
| `astral.list.push_unique` | 1 | implemented |  |

## astral.log

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.log` | 26 | implemented |  |

## astral.media

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.media.offer_pick` | 1 | partial | no media picker offer surface |
| `astral.media.on_save` | 2 | partial | save interception is partial |
| `astral.media.picked` | 2 | partial | picked-media registry is partial |
| `astral.media.set_audio_rate` | 2 | partial | playback rate is partial |

## astral.messages

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.messages.get_text` | 2 | implemented |  |
| `astral.messages.hook` | 7 | implemented |  |
| `astral.messages.layer` | 5 | partial | bubble restyle is partial |
| `astral.messages.preview` | 1 | partial | composer preview is partial |
| `astral.messages.send_local` | 1 | implemented |  |
| `astral.messages.set_text` | 2 | implemented |  |
| `astral.messages.transform` | 3 | implemented |  |

## astral.names

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.names` | 4 | implemented |  |
| `astral.names.make` | 6 | implemented |  |
| `astral.names.read` | 4 | implemented |  |

## astral.net

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.net` | 11 | implemented |  |
| `astral.net.intercept` | 30 | partial | request rewriting is partial |
| `astral.net.release` | 6 | partial |  |
| `astral.net.request` | 26 | implemented |  |
| `astral.net.respond` | 4 | partial | response synthesis is partial |

## astral.on_stop

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.on_stop` | 5 | implemented |  |

## astral.permissions

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.permissions` | 1 | implemented |  |
| `astral.permissions.any` | 4 | implemented |  |

## astral.protobuf

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.protobuf.set_bool_path` | 2 | partial | protobuf synced settings |

## astral.secrets

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.secrets.delete` | 2 | implemented |  |
| `astral.secrets.get` | 2 | implemented |  |
| `astral.secrets.set` | 3 | implemented |  |

## astral.settings

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.settings` | 4 | implemented |  |
| `astral.settings.button` | 2 | implemented |  |
| `astral.settings.choice` | 5 | implemented |  |
| `astral.settings.get` | 67 | implemented |  |
| `astral.settings.list` | 4 | implemented |  |
| `astral.settings.notice` | 1 | implemented |  |
| `astral.settings.number` | 11 | implemented |  |
| `astral.settings.on_change` | 33 | implemented |  |
| `astral.settings.option` | 149 | implemented |  |
| `astral.settings.section` | 73 | implemented |  |
| `astral.settings.set` | 11 | implemented |  |
| `astral.settings.switch` | 30 | implemented |  |
| `astral.settings.text` | 2 | implemented |  |
| `astral.settings.values` | 71 | implemented |  |

## astral.sleep

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.sleep` | 2 | implemented |  |

## astral.snowflake

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.snowflake.from_time` | 1 | implemented |  |
| `astral.snowflake.timestamp` | 3 | implemented |  |

## astral.storage

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.storage.account` | 2 | implemented |  |
| `astral.storage.get` | 19 | implemented |  |
| `astral.storage.remove` | 1 | implemented |  |
| `astral.storage.set` | 25 | implemented |  |

## astral.tap

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.tap` | 1 | implemented |  |

## astral.text

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.text.graphemes` | 2 | implemented |  |
| `astral.text.length` | 8 | implemented |  |
| `astral.text.truncate` | 11 | implemented |  |

## astral.time

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.time` | 1 | implemented |  |
| `astral.time.after` | 54 | implemented |  |
| `astral.time.cancel` | 7 | implemented |  |
| `astral.time.every` | 2 | implemented |  |
| `astral.time.iso` | 10 | implemented |  |
| `astral.time.now_ms` | 68 | implemented |  |
| `astral.time.parse` | 2 | implemented |  |

## astral.toasts

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.toasts.error` | 4 | implemented |  |
| `astral.toasts.info` | 3 | implemented |  |
| `astral.toasts.show` | 6 | implemented |  |
| `astral.toasts.success` | 1 | implemented |  |
| `astral.toasts.warning` | 1 | implemented |  |

## astral.ui

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.ui.alert` | 1 | implemented |  |
| `astral.ui.app_background` | 2 | partial |  |
| `astral.ui.build` | 10 | implemented |  |
| `astral.ui.can_send_staged` | 1 | partial |  |
| `astral.ui.cancel_web_auth` | 1 | partial |  |
| `astral.ui.composer` | 3 | implemented |  |
| `astral.ui.composer_button` | 4 | partial | pill only |
| `astral.ui.composer_channel` | 5 | implemented |  |
| `astral.ui.composer_dock_size` | 1 | partial |  |
| `astral.ui.composer_replying` | 1 | partial |  |
| `astral.ui.composer_text` | 7 | implemented |  |
| `astral.ui.confirm` | 8 | implemented |  |
| `astral.ui.copy` | 11 | implemented |  |
| `astral.ui.decorate` | 7 | partial | avatar decoration overlay is partial |
| `astral.ui.dismiss` | 2 | implemented |  |
| `astral.ui.dismiss_notifications` | 2 | partial |  |
| `astral.ui.focus_composer` | 2 | implemented |  |
| `astral.ui.haptic` | 3 | implemented |  |
| `astral.ui.image_rewrite` | 3 | partial |  |
| `astral.ui.insert` | 32 | partial | rendered as a Cordz pill, not a Phoenix node |
| `astral.ui.insert_text` | 6 | implemented |  |
| `astral.ui.last_message` | 1 | partial |  |
| `astral.ui.last_press` | 1 | partial |  |
| `astral.ui.media_under` | 1 | partial |  |
| `astral.ui.menu_action` | 4 | implemented |  |
| `astral.ui.message_action` | 14 | implemented |  |
| `astral.ui.message_background` | 1 | partial |  |
| `astral.ui.mount` | 1 | partial |  |
| `astral.ui.node` | 16 | partial | only Cordz insert nodes are visible |
| `astral.ui.notify` | 3 | implemented |  |
| `astral.ui.open` | 10 | implemented |  |
| `astral.ui.open_channel` | 4 | implemented |  |
| `astral.ui.paste` | 1 | implemented |  |
| `astral.ui.patch` | 33 | partial | Phoenix node patching has no public surface |
| `astral.ui.pick_date` | 3 | partial | returns today |
| `astral.ui.picture_in_picture` | 1 | partial | no PiP surface yet |
| `astral.ui.press` | 11 | implemented |  |
| `astral.ui.privacy_screen` | 2 | partial | no blur-overlay surface yet |
| `astral.ui.profile_tab` | 1 | partial | no profile-tab surface yet |
| `astral.ui.refresh` | 69 | implemented |  |
| `astral.ui.relabel` | 5 | partial | Phoenix labels are not addressable |
| `astral.ui.screen` | 1 | implemented |  |
| `astral.ui.share_file` | 1 | implemented |  |
| `astral.ui.sheet` | 32 | implemented |  |
| `astral.ui.style_sheets` | 1 | partial |  |
| `astral.ui.style_text` | 6 | partial | Phoenix text runs cannot be restyled |
| `astral.ui.text_transform` | 4 | partial |  |
| `astral.ui.text_width` | 1 | implemented |  |
| `astral.ui.theme` | 1 | implemented |  |
| `astral.ui.toast` | 55 | implemented |  |
| `astral.ui.tooltip` | 7 | implemented |  |
| `astral.ui.web_auth` | 2 | partial | opens browser, no callback capture |

## astral.web

| API | Calls | Status | Note |
| --- | ---: | --- | --- |
| `astral.web.inject` | 3 | unsupported | webview script injection is not supported |

## Per-plugin expectation

Of 100 plugins: **15 expected to load** (only implemented APIs), **83 partial** (at least one partial/unsupported API), **2 blocked** at import (fake Nitro / adblock / premium bypass).

### Expected to load

`clear-urls`, `dictionary`, `discord-status`, `i-love-spam`, `live-markdown`, `mention-haptics`, `new-guild-settings`, `one-ping-per-dm`, `song-link-converter`, `stream-codec-selector`, `text-replace`, `undo-send`, `unsuppress-embeds`, `view-raw`, `zip-preview`

### Partial

`add-attachments`, `always-animate`, `always-trust`, `anonymise-filenames`, `avatar-radius`, `better-ban-reasons`, `better-status-indicators`, `better-you-bar`, `blur-nsfw`, `call-join-confirmation`, `channel-typing-indicators`, `character-counter`, `chat-bubbles`, `chatbox-avatar`, `cross-mod-badges`, `custom-commands`, `custom-rpc`, `custom-upload-hosts`, `dashless`, `dearrow`, `declutter`, `enhanced-blocking`, `expression-tools`, `file-size-on-picker`, `fix-gif-download`, `fix-youtube-embeds`, `force-owner-crown`, `gif-collections`, `gif-paste`, `gif-provider-switcher`, `hide-unusable-expressions`, `highlight-replies`, `image-embeds`, `irc-colors`, `left-handed-mode`, `local-notifications`, `mark-all-as-read`, `media-favorites`, `mention-avatars`, `message-burst`, `message-colors`, `message-latency`, `message-link-embeds`, `message-logger`, `message-text-size`, `more-user-tags`, `music-previews`, `music-rich-presence`, `new-member-sprout`, `no-pending-count`, `no-reply-mention`, `no-typing-animation`, `picker-video-previews`, `picture-in-picture`, `platform-indicators`, `preview-message`, `privacy-screen`, `pronoundb`, `quick-delete`, `quote-card`, `reaction-avatars`, `relationship-notifier`, `reviewdb`, `role-color-everywhere`, `save-to-album`, `selectable-bios`, `send-timestamps`, `settings-theme`, `shiki-codeblocks`, `show-image-links`, `show-me-your-name`, `show-timeout-duration`, `silent-typing`, `slowmode-queue`, `split-large-messages`, `sticker-preview`, `sticker-sizes`, `tone-indicators`, `translate`, `typing-avatars`, `unit-conversion`, `valid-user`, `voice-message-tools`

### Blocked

`fake-nitro`, `youtube-adblock`
