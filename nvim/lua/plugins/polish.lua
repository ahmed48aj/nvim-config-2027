-- Polish: smooth motion, indent guides, inline colour swatches, undo history.

-- Smooth scrolling and cursor movement. Set `cursor = { enable = false }` here
-- if the cursor animation ever feels laggy on a slow machine.
require("mini.animate").setup({})

-- Indent guides, drawn only where there is indentation to show.
require("mini.indentscope").setup({
  symbol = "│",
  options = { try_as_border = true },
})

-- Sticky function/class header at the top when you scroll inside a long block.
-- line_numbers is off so the context reads like a quiet extension of the code.
require("treesitter-context").setup({
  enable = true,
  max_lines = 3,
  min_window_height = 10,
  line_numbers = false,
  mode = "cursor",
})

-- Bright active indent guide (VSCode highlights the guide at the cursor's
-- level). mini.indentscope links it to Delimiter, which is muted in most
-- themes, so point it at a bright semantic colour after every colorscheme.
vim.api.nvim_create_autocmd("ColorScheme", {
  group = vim.api.nvim_create_augroup("nvim-lite-scope-hl", { clear = true }),
  callback = function()
    vim.api.nvim_set_hl(0, "MiniIndentscopeSymbol", { link = "DiagnosticHint" })
    vim.api.nvim_set_hl(0, "MiniIndentscopeSymbolOff", { link = "MiniIndentscopeSymbol" })
  end,
})

-- Decorated scrollbar on the right: cursor position plus diagnostic, search,
-- git-hunk and quickfix marks. Colours come from the active colorscheme.
require("satellite").setup({
  current_only = false,
  excluded_filetypes = { "oil", "undotree", "help", "terminal" },
  handlers = {
    cursor = { enable = true },
    search = { enable = true },
    diagnostic = { enable = true },
    gitsigns = { enable = true },
    marks = { enable = false },
    quickfix = { enable = true },
  },
})

-- Jump out of brackets/quotes with <Tab>. blink.cmp loads after this and chains
-- its Tab mapping back to tabout when no snippet/completion is active.
require("tabout").setup({
  act_as_tab = true,
  act_as_shift_tab = false,
  completion = false, -- blink handles the completion menu, not the native pum
})

-- TODO/FIXME/NOTE in comments. Hex colours used to be highlighted here, but
-- colorizer.lua does that (and more) in every buffer, so it owns swatches now.
local hipatterns = require("mini.hipatterns")
hipatterns.setup({
  highlighters = {
    fixme = { pattern = "%f[%w]()FIXME()%f[%W]", group = "MiniHipatternsFixme" },
    hack = { pattern = "%f[%w]()HACK()%f[%W]", group = "MiniHipatternsHack" },
    todo = { pattern = "%f[%w]()TODO()%f[%W]", group = "MiniHipatternsTodo" },
    note = { pattern = "%f[%w]()NOTE()%f[%W]", group = "MiniHipatternsNote" },
  },
})

-- Inline colour swatches for hex, rgb(), hsl() and CSS colours, in all files.
-- colorizer.lua still calls vim.tbl_flatten, which Neovim 0.12 deprecates with
-- a startup warning; vim.iter gives the same one-level flatten silently.
vim.tbl_flatten = function(t)
  return vim.iter(t):flatten(1):totable()
end
require("colorizer").setup({ "*" }, {
  RGB = true,
  RRGGBB = true,
  names = false,
  RRGGBBAA = true,
  rgb_fn = true,
  hsl_fn = true,
  css = true,
  css_fn = true,
})

-- Undo history as a split on the left; the toggle is <leader>uU in keymaps.
vim.g.undotree_WindowLayout = 2
vim.g.undotree_SplitWidth = 30
vim.g.undotree_SetFocusWhenToggle = 1
