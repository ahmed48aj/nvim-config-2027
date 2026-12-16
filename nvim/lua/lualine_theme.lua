-- Statusline, and the theme picker he actually uses (<leader>fL, <leader>fl).
local M = {}

M.themes = {
  "auto",
  "ayu",
  "ayu_dark",
  "ayu_light",
  "ayu_mirage",
  "base16",
  "codedark",
  "dracula",
  "everforest",
  "gruvbox",
  "gruvbox_dark",
  "gruvbox_light",
  "gruvbox-material",
  "horizon",
  "iceberg",
  "iceberg_dark",
  "iceberg_light",
  "jellybeans",
  "material",
  "modus-vivendi",
  "molokai",
  "moonfly",
  "nightfly",
  "nord",
  "OceanicNext",
  "onedark",
  "onelight",
  "palenight",
  "PaperColor",
  "papercolor_dark",
  "papercolor_light",
  "powerline",
  "powerline_dark",
  "pywal",
  "seoul256",
  "solarized",
  "solarized_dark",
  "solarized_light",
  "Tomorrow",
  "tomorrow_night",
  "wombat",
}

local FILE = vim.fn.stdpath("config") .. "/.last_lualine_theme"
M.opts = nil

function M.load()
  local f = io.open(FILE, "r")
  if not f then
    return "auto"
  end
  local raw = vim.trim(f:read("*a") or "")
  f:close()
  for _, t in ipairs(M.themes) do
    if t == raw then
      return raw
    end
  end
  return "auto"
end

function M.save(name)
  local f = io.open(FILE, "w")
  if f then
    f:write(name)
    f:close()
  end
end

function M.set(name)
  if not M.opts then
    return
  end
  M.opts.options.theme = name
  pcall(function()
    require("lualine").setup(M.opts)
  end)
end

function M.next()
  local current = M.load()
  for i, name in ipairs(M.themes) do
    if name == current then
      local nxt = M.themes[i % #M.themes + 1]
      M.save(nxt)
      M.set(nxt)
      return
    end
  end
  M.save(M.themes[1])
  M.set(M.themes[1])
end

function M.pick()
  local before = M.load()
  require("fzf-lua").fzf_exec(M.themes, {
    prompt = "Lualine theme> ",
    actions = {
      ["default"] = function(selected)
        local name = selected and selected[1]
        if not name then
          return
        end
        M.save(name)
        M.set(name)
      end,
    },
    winopts = {
      on_close = function()
        if M.load() == before then
          return
        end
      end,
    },
  })
end

return M
