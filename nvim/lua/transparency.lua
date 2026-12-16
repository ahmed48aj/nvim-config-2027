-- Transparency: a persisted on/off switch, applied on top of any colorscheme.
local M = {}

local config = vim.fn.stdpath("config")
local STATE = config .. "/.last_transparency"

M.groups = {
  -- editor chrome
  "Normal",
  "NormalNC",
  "SignColumn",
  "EndOfBuffer",
  "WinSeparator",
  "VertSplit",
  "StatusLine",
  "StatusLineNC",
  "LineNr",
  "CursorLineNr",
  "CursorLine",
  "WinBar",
  "WinBarNC",
  "TabLine",
  "TabLineFill",
  "TabLineSel",
  -- floats and pickers
  "NormalFloat",
  "FloatBorder",
  "FloatTitle",
  "Pmenu",
  "PmenuSel",
  "PmenuSbar",
  "PmenuThumb",
  -- fzf-lua
  "FzfLuaNormal",
  "FzfLuaBorder",
  "FzfLuaTitle",
  "FzfLuaPreviewNormal",
  "FzfLuaPreviewBorder",
  "FzfLuaPreviewTitle",
  -- oil
  "OilNormal",
  "OilFloatNormal",
  "OilPreviewNormal",
  "OilListBorder",
  "OilFloatBorder",
  -- which-key
  "WhichKeyFloat",
  "WhichKeyNormal",
  -- blink.cmp
  "BlinkCmpMenu",
  "BlinkCmpMenuBorder",
  "BlinkCmpDoc",
  "BlinkCmpDocBorder",
  "BlinkCmpSignatureHelp",
  "BlinkCmpSignatureHelpBorder",
  -- quickfix
  "QuickFixLine",
}

local function clear_bg()
  for _, group in ipairs(M.groups) do
    local ok, hl = pcall(vim.api.nvim_get_hl, 0, { name = group })
    if ok and next(hl) ~= nil then
      hl.bg = nil
      pcall(vim.api.nvim_set_hl, 0, group, hl)
    end
  end
end

function M.apply()
  if not vim.g.transparent then
    return
  end
  clear_bg()
  vim.opt.fillchars:append({ vert = " " })
end

function M.enabled()
  return vim.g.transparent == true
end

function M.set(on)
  vim.g.transparent = on and true or false
  local f = io.open(STATE, "w")
  if f then
    f:write(vim.g.transparent and "1" or "0")
    f:close()
  end
  if vim.g.transparent then
    M.apply()
  else
    -- reloading is how the backgrounds come back. Use the name from
    -- .last_theme where there is one: some schemes (solarized-osaka-vivid)
    -- rewrite `vim.g.colors_name` to their base name.
    local name = require("theme").saved() or vim.g.colors_name
    if name then
      pcall(vim.cmd.colorscheme, name)
    end
  end
end

function M.toggle()
  M.set(not M.enabled())
end

-- persisted state
local f = io.open(STATE, "r")
if f then
  local val = f:read("*a")
  f:close()
  vim.g.transparent = vim.trim(val or "0") == "1"
else
  vim.g.transparent = false
end

-- survive `:colorscheme` / the theme picker
vim.api.nvim_create_autocmd("ColorScheme", {
  group = vim.api.nvim_create_augroup("ryoku-transparency", { clear = true }),
  callback = function()
    M.apply()
  end,
})

M.apply()

return M
