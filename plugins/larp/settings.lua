--- Larpcord plugin settings for Cordz
-- This module provides a minimal settings table that Cordz can display
-- in its plugin‑settings UI (if the host app supports it).
-- Add real preferences as needed; the returned table is the data
-- Cordz will render.

local M = {
  id = "larp_settings",
  name = "Larpcord Larp Settings",
  -- Example sections that Cordz may show as tabs or accordion groups.
  sections = {
    {
      title = "Badges",
      toggles = {
        {
          key = "enable_badges",
          title = "Enable fake badges",
          type = "toggle",
          default = false,
          description = "Show locally‑fake badges in your profile.",
        },
      },
    },
    {
      title = "Nitro",
      toggles = {
        {
          key = "enable_nitro",
          title = "Enable Nitro look",
          type = "toggle",
          default = false,
          description = "Apply a Nitro badge and profile theme.",
        },
      },
    },
    {
      title = "Avatar",
      toggles = {
        {
          key = "enable_avatar_frame",
          title = "Avatar frame",
          type = "toggle",
          default = false,
          description = "Show a decorative avatar frame.",
        },
      },
    },
    {
      title = "Verified check",
      toggles = {
        {
          key = "enable_verified",
          title = "Show verified badge",
          type = "toggle",
          default = false,
          description = "Add a verified check mark next to your name.",
        },
      },
    },
    {
      title = "Fake connections",
      toggles = {
        {
          key = "enable_fake_connections",
          title = "Enable fake connections",
          type = "toggle",
          default = false,
          description = "Display made‑up connections (Spotify, Steam, etc.).",
        },
      },
    },
    {
      title = "Presets",
      toggles = {
        {
          key = "load_preset_path",
          title = "Preset file path",
          type = "text",
          default = "",
          description = "Path to a .larp.json preset file to load.",
        },
        {
          key = "save_preset_path",
          title = "Save preset path",
          type = "text",
          default = "",
          description = "Path where to save a .larp.json preset.",
        },
      },
    },
  },
}

-- Called by Cordz when the plugin's settings page is opened.
function M.onOpen()
  print("[Larpcord] opening settings – load your UI here")
  -- Cordz will iterate over M.sections and render the defined toggles/text fields.
  -- You can hook into changes, e.g. M.onSettingChanged(key, value)
end

-- Optional: handle a setting change (if Cordz calls this).
function M.onSettingChanged(key, value)
  print("[Larpcord] setting changed:", key, "->", value)
  -- Implement any side‑effects here (e.g. apply a badge, change a theme).
end

return M
