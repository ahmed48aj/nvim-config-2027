-- The colorscheme: saved name from .last_theme. `ryoku` follows the live
-- wallpaper palette exactly; tokyonight keeps the old tinted-on_colors bridge;
-- everything else is a plain, static theme.
local uv = vim.uv or vim.loop
local config = vim.fn.stdpath("config")
local SAVED = config .. "/.last_theme"
local COLORS = vim.fn.expand("~/.cache/ryoku/colors.json")

local function read(path)
  local f = io.open(path, "r")
  if not f then
    return nil
  end
  local body = f:read("*a")
  f:close()
  return body
end

local themes = require("plugins.themes")
local M = {}

-- A cheap fingerprint of the palette file. Re-reading the JSON is only done on
-- an actual apply; a focus change or an unrelated repaint does no work.
local function mtime(st)
  local m = st and st.mtime
  if not m then
    return ""
  end
  return tostring(m.sec) .. "." .. tostring(m.nsec or 0)
end
local seen = mtime(uv.fs_stat(COLORS))
local timer = nil

function M.saved()
  local raw = read(SAVED)
  if not raw then
    return nil
  end
  local name = vim.trim(raw)
  return name ~= "" and name or nil
end

function M.save(name)
  local f = io.open(SAVED, "w")
  if f then
    f:write(name, "\n")
    f:close()
  end
end

local function note_palette()
  seen = mtime(uv.fs_stat(COLORS))
end

-- Apply a scheme by name and remember it only if it loaded. Saving first would
-- leave a broken name in .last_theme, and every later startup would silently
-- fall back to tokyonight while still claiming the broken one was chosen.
function M.set(name)
  if not name then
    return false
  end
  if name ~= "ryoku" then
    themes.setup_family(themes.family(name))
  end
  if not pcall(vim.cmd.colorscheme, name) then
    return false
  end
  note_palette()
  M.save(name)
  return true
end

local function palette()
  local raw = read(COLORS)
  if not raw then
    return nil
  end
  local ok, p = pcall(vim.json.decode, raw)
  if not ok or type(p) ~= "table" or not p.color0 then
    return nil
  end
  return p
end

-- map the base16 palette onto tokyonight's colour slots (run on every apply)
local function tint(c)
  local p = palette()
  if not p then
    return
  end
  c.bg, c.bg_dark, c.bg_float = p.color0, p.color0, p.color0
  c.bg_popup, c.bg_sidebar, c.bg_statusline = p.color0, p.color0, p.color0
  c.fg, c.fg_dark, c.fg_gutter, c.comment = p.color7, p.color8, p.color8, p.color8
  c.red, c.green, c.yellow = p.color1, p.color2, p.color3
  c.blue, c.magenta, c.cyan = p.color4, p.color5, p.color6
  c.purple, c.teal, c.orange = p.color5, p.color6, p.color3
end

function M.apply()
  local name = M.saved()

  -- The one theme that IS the desktop palette. colors/ryoku.lua reads the JSON
  -- at apply time, so no setup() call and no tokyonight middleman is involved.
  if name == "ryoku" and pcall(vim.cmd.colorscheme, "ryoku") then
    note_palette()
    return
  end

  local family = themes.family(name or "") or "tokyonight"
  themes.setup_family(family)

  -- tokyonight is the one other theme that takes the wallpaper palette, so it
  -- is the only one that needs a setup() call of its own.
  if family == "tokyonight" then
    local ok, tokyonight = pcall(require, "tokyonight")
    if ok then
      local opts = themes.opts["tokyonight"]
      opts.on_colors = tint
      pcall(tokyonight.setup, opts)
    end
  end

  if name and name ~= "ryoku" and pcall(vim.cmd.colorscheme, name) then
    note_palette()
    return
  end
  if not pcall(vim.cmd.colorscheme, "tokyonight-night") then
    vim.cmd.colorscheme("habamax")
  end
  note_palette()
end

-- Re-apply only the following theme when the daemon rewrites the palette. The
-- mtime gate means a focus change (or a 2 s tick) with no palette change does
-- nothing. Other colorschemes are ignored, even if the palette keeps changing.
local function follow_palette()
  local name = vim.g.colors_name or ""
  local following = name == "ryoku" or name:find("tokyonight") ~= nil
  if not following then
    return
  end
  local now = mtime(uv.fs_stat(COLORS))
  if now == seen then
    return
  end
  seen = now
  pcall(vim.cmd.colorscheme, name)
end

local function stop_watch()
  if timer then
    timer:stop()
    timer:close()
    timer = nil
  end
end

-- The timer exists only while `ryoku` is active, so picking any other theme
-- costs nothing. A ColorScheme autocmd starts/stops it, including when the
-- change comes from `:colorscheme` rather than the picker.
local function watch()
  if vim.g.colors_name ~= "ryoku" then
    stop_watch()
    return
  end
  if timer then
    if timer:is_active() then
      return
    end
    timer:close()
    timer = nil
  end
  timer = uv.new_timer()
  if timer then
    timer:start(2000, 2000, function()
      vim.schedule(follow_palette)
    end)
  end
end

vim.api.nvim_create_autocmd("ColorScheme", {
  callback = function()
    watch()
  end,
})
vim.api.nvim_create_autocmd("FocusGained", {
  callback = follow_palette,
})

M.apply()

return M
