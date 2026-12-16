-- Interface: icons first (lualine and oil ask for them), then statusline, then keys help.
require("mini.icons").setup()
MiniIcons.mock_nvim_web_devicons()

-- LSP breadcrumbs for the winbar (lua/winbar.lua renders them after the path).
-- Attached from LspAttach in lsp.lua, only for servers with document symbols.
require("nvim-navic").setup({
  highlight = true,
  separator = " › ",
  depth_limit = 5,
})

-- Inlay hints should stay readable but never compete with code. Each theme
-- defines LspInlayHint differently (some bright, some with a background), so
-- derive a muted colour from Normal after every colorscheme change.
local function muted(fg, bg, amount)
  local function rgb(color)
    color = string.format("%06x", color)
    return tonumber(color:sub(1, 2), 16), tonumber(color:sub(3, 4), 16), tonumber(color:sub(5, 6), 16)
  end
  local r, g, b = rgb(fg)
  local br, bc, bb = rgb(bg)
  local function mix(a, c)
    return math.floor(a + (c - a) * amount + 0.5)
  end
  return mix(r, br) * 65536 + mix(g, bc) * 256 + mix(b, bb)
end

vim.api.nvim_create_autocmd("ColorScheme", {
  group = vim.api.nvim_create_augroup("nvim-lite-inlay-hl", { clear = true }),
  callback = function()
    local normal = vim.api.nvim_get_hl(0, { name = "Normal" })
    local light = vim.o.background == "light"
    local fg = normal.fg or (light and 0x000000 or 0xffffff)
    local bg = normal.bg or (light and 0xffffff or 0x000000)
    -- A fresh target group (no bg, no italic) avoids inheriting a theme's
    -- background or italic Comment styling through the link.
    vim.api.nvim_set_hl(0, "NvimLiteInlayHint", { fg = muted(fg, bg, 0.45), italic = false })
    vim.api.nvim_set_hl(0, "LspInlayHint", { link = "NvimLiteInlayHint" })
  end,
})

-- Named groups: without them <Space> is a flat wall of 30-odd mappings.
-- Only prefixes that actually open a submenu get a group; <leader>a is a
-- single command, so it keeps its own description.
require("which-key").setup({
  spec = {
    { "<leader>c", group = "code" },
    { "<leader>f", group = "find" },
    { "<leader>g", group = "git" },
    { "<leader>s", group = "search/replace" },
    { "<leader>u", group = "ui/toggles" },
    { "<leader>x", group = "diagnostics" },
  },
})

local lualine_theme = require("lualine_theme")

lualine_theme.opts = {
  options = {
    icons_enabled = true,
    theme = lualine_theme.load(),
    component_separators = { left = "", right = "" },
    section_separators = { left = "", right = "" },
    always_divide_middle = true,
  },
  sections = {
    lualine_a = { "branch" },
    lualine_b = { "mode" },
    lualine_c = {
      {
        "diagnostics",
        sources = { "nvim_diagnostic" },
        sections = { "error", "warn" },
        symbols = { error = " ", warn = " " },
      },
    },
    lualine_x = {
      {
        "diff",
        colored = true,
        symbols = { added = " ", modified = " ", removed = " " },
      },
      "fileformat",
      "filetype",
    },
    lualine_y = { "location" },
    lualine_z = {
      function()
        local line = vim.fn.line(".")
        local total = vim.fn.line("$")
        local chars = { "", "", "" }
        local ratio = total > 0 and line / total or 0
        return chars[math.max(1, math.ceil(ratio * #chars))] .. " " .. math.floor(ratio * 100) .. "%%"
      end,
    },
  },
}

require("lualine").setup(lualine_theme.opts)

vim.keymap.set("n", "<leader>fL", lualine_theme.pick, { desc = "Pick Lualine Theme" })
vim.keymap.set("n", "<leader>fl", lualine_theme.next, { desc = "Next Lualine Theme" })
