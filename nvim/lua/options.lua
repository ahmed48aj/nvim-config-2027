local opt = vim.opt

opt.termguicolors = true
-- VSCode-like thin bar while typing, block otherwise so the mode is obvious
-- without relying on the statusline. Replace/operator-pending get an underline.
opt.guicursor = "a:block,n-v:block,i-ci:ver25,r-cr:hor20,o:hor50"

-- vim-matchup: light the pair surrounding the cursor, not just a bracket under
-- it. These must be set before the plugin's own script runs.
vim.g.matchup_matchparen_deferred = 1
vim.g.matchup_matchparen_hi_surround_always = 1
vim.g.matchup_matchparen_offscreen = {}

opt.cursorline = true
opt.number = true
opt.relativenumber = true
opt.signcolumn = "yes"
opt.splitbelow = true
opt.splitright = true
opt.wrap = false
opt.smoothscroll = true
opt.laststatus = 3
opt.showmode = false
-- top-of-window bar with the current file's path (lua/winbar.lua)
opt.winbar = "%{%v:lua.require('winbar').render()%}"
opt.scrolloff = 4
opt.undofile = true
opt.updatetime = 250

-- search: case-insensitive until an uppercase letter is typed, and show the
-- result of :s/… while it is being typed
opt.ignorecase = true
opt.smartcase = true
opt.inccommand = "split"
opt.hlsearch = true

-- native floats (K, :help, diagnostics) match the rounded pickers
opt.winborder = "rounded"
opt.pumheight = 12

-- clipboard: only when a tool exists and we are not over SSH
local has_tool = vim.fn.executable("wl-copy") == 1 or vim.fn.executable("xclip") == 1 or vim.fn.executable("xsel") == 1
if not vim.env.SSH_CONNECTION and has_tool then
  opt.clipboard = "unnamedplus"
end

-- spell check only where prose gets written, never in code
vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("nvim-lite-spell", { clear = true }),
  pattern = { "markdown", "gitcommit", "text", "tex" },
  callback = function()
    vim.opt_local.spell = true
    vim.opt_local.spelllang = { "en_us" }
  end,
})
