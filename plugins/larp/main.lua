--- Larp plugin skeleton for Cordz
-- Add real implementation code inside each function.
-- All API calls must use Cordz's exposed Astral API;

local M = {
  id = "larp",
  name = "Larpcord Larp",
  description = "Larpcord larp plugin (placeholder)",
  version = "0.1.0",
  minAPIVersion = "1.0.0",
  permissions = {},
  networkHosts = {},
  authors = { "AquAxs" },
}

--- -------------------------------------------------
--- 1️⃣ Badges
--- Attempt to add a badge by ID.  Cordz may expose a function
--- such as `CordzAddBadge(badgeId)` – replace with the actual
--- API you have available.
function M.addBadge(badgeId)
  -- placeholder: just log what was requested
  print("[Larpcord] requesting badge:", badgeId)
  -- if Cordz provides a global, do e.g. CordzAddBadge(badgeId)
end

--- -------------------------------------------------
--- 2️⃣ Nitro appearance
--- Example: set a nitro badge tier.
function M.setNitroTier(tier)
  print("[Larpcord] setting nitro tier:", tier)
  -- Cordz may have a function like `CordzSetNitroTier(tier)`
end

--- -------------------------------------------------
--- 3️⃣ Avatar / decorations
--- Apply a decorative avatar frame.
function M.applyAvatarFrame(frameName)
  print("[Larpcord] applying avatar frame:", frameName)
  -- Cordz may expose `CordzSetAvatarFrame(frameName)`
end

--- -------------------------------------------------
--- 4️⃣ Verified check
--- Toggle the verified badge.
function M.setVerified(enabled)
  print("[Larpcord] setting verified:", enabled)
  -- Cordz may expose `CordzSetVerified(enabled)`
end

--- -------------------------------------------------
--- 5️⃣ Fake connections
--- Add a fake connection (e.g. Spotify, Steam).
function M.addFakeConnection(name, service)
  print("[Larpcord] adding fake connection", service, "‑", name)
  -- Cordz may expose `CordzAddConnection(service, name)`
end

--- -------------------------------------------------
--- 6️⃣ Presets (load/save)
--- A very simple JSON‑based preset system.
function M.loadPreset(path)
  local ok, err = pcall(function()
    local data = love.filesystem.read(path) -- placeholder
    print("[Larpcord] loaded preset from", path)
    return data
  end)
  if not ok then print("Error loading preset:", err) end
  return ok and err -- dummy return
end

function M.savePreset(path, data)
  local ok, err = pcall(function()
    love.filesystem.write(path, data) -- placeholder
    print("[Larpcord] saved preset to", path)
  end)
  if not ok then print("Error saving preset:", err) end
  return ok and err
end

--- -------------------------------------------------
--- Lifecycle hooks called by Cordz
function M.onStart()
  print("[Larpcord] plugin started – add your init code here")
  -- e.g. register timers, load resources, etc.
end

function M.onStop()
  print("[Larpcord] plugin stopped – clean up resources")
  -- e.g. unregister hooks, free memory
end

return M