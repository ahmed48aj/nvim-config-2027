-- The twelve colorschemes he actually uses, with the opts he had them at.
-- Nothing is sourced at startup: `theme` picks one by name, the rest wait on
-- the runtimepath.
local M = {}

M.opts = {
  ["tokyonight"] = { style = "night" }, -- setup happens in lua/theme.lua (tint)
  ["catppuccin"] = { flavour = "mocha" },
  ["kanagawa"] = { theme = "wave" },
  ["solarized-osaka"] = { transparent = false, terminal_colors = true },
  ["melange"] = {},
  ["fluoromachine"] = { glow = true, theme = "fluoromachine" },
  ["miasma"] = {},
  ["gruvbox"] = {
    terminal_colors = true,
    undercurl = true,
    underline = true,
    bold = true,
    italic = { strings = true, emphasis = true, comments = true, operators = false, folds = true },
    strikethrough = true,
    invert_selection = false,
    invert_signs = false,
    invert_tabline = false,
    inverse = true,
    contrast = "",
    dim_inactive = false,
  },
  ["gruvbox-baby"] = {},
  ["colorbuddy"] = {},
  ["vim-vividchalk"] = {},
  ["pywal16"] = {},
}

-- Only the family that is actually about to be applied gets set up: running
-- five `setup()` calls to show one colourscheme cost ~5 ms at startup.
local families = {
  "solarized-osaka",
  "gruvbox-baby", -- before gruvbox, it is a prefix match otherwise
  "catppuccin",
  "kanagawa",
  "fluoromachine",
  "gruvbox",
  "melange",
  "miasma",
  "colorbuddy",
  "vim-vividchalk",
  "pywal16",
  "tokyonight",
}

-- The five that need a `setup()` call before `:colorscheme` looks right.
local setups = {
  ["catppuccin"] = "catppuccin",
  ["kanagawa"] = "kanagawa",
  ["solarized-osaka"] = "solarized-osaka",
  ["fluoromachine"] = "fluoromachine",
  ["gruvbox"] = "gruvbox",
}

-- `:colorscheme` names, which are what `.last_theme` stores.
function M.available()
  local names = vim.fn.getcompletion("", "color")
  table.sort(names)
  return names
end

--- Which repo family a `:colorscheme` name belongs to (`tokyonight-night` -> `tokyonight`).
---@param name string
---@return string?
function M.family(name)
  for _, family in ipairs(families) do
    if name:sub(1, #family) == family then
      return family
    end
  end
  return nil
end

local done = {}

function M.setup_family(family)
  if not family or done[family] then
    return
  end
  done[family] = true

  vim.g.gruvbox_baby_function_style = "NONE"
  vim.g.gruvbox_baby_keyword_style = "italic"

  local module = setups[family]
  if not module then
    return
  end
  local ok, mod = pcall(require, module)
  if ok and type(mod.setup) == "function" then
    pcall(mod.setup, M.opts[family] or {})
  end
end

return M
