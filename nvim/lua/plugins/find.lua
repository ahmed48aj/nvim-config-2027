-- Finding and browsing: fzf-lua for search, oil for the filesystem.
local map = vim.keymap.set

-- Flash: labelled jumps in / searches, f/F/t/T motions and treesitter nodes.
-- f/F/t/T are enhanced automatically; these keys add the standalone modes.
require("flash").setup({
  search = { mode = "search" },
  modes = {
    search = { enabled = true },
    char = { jump_labels = true, autohide = true },
  },
})
map({ "n", "x", "o" }, "s", function()
  require("flash").jump()
end, { desc = "Flash jump" })
map({ "n", "x", "o" }, "S", function()
  require("flash").treesitter()
end, { desc = "Flash treesitter" })
map("o", "r", function()
  require("flash").remote()
end, { desc = "Remote flash" })
map({ "o", "x" }, "R", function()
  require("flash").treesitter_search()
end, { desc = "Flash treesitter search" })
map("c", "<C-s>", function()
  require("flash").toggle()
end, { desc = "Toggle flash search" })

-- fzf-lua is the single most expensive require in the tree (~14 ms measured at
-- startup), so it is configured the first time a picker is opened instead.
local configured = false
local function fzf()
  local mod = require("fzf-lua")
  if not configured then
    configured = true
    mod.setup({
      winopts = { border = "rounded", preview = { border = "rounded" } },
      keymap = { builtin = { ["<C-j>"] = "down", ["<C-k>"] = "up" } },
    })
  end
  return mod
end

local function picker(fn)
  return function()
    fzf()[fn]()
  end
end

-- vim.ui.select through fzf-lua: code actions with several candidates (and any
-- other built-in prompt) get the same rounded, fuzzy picker as the search
-- commands. Registered on the first prompt, not at startup, because the
-- fzf-lua require is the most expensive one in the tree (~14 ms).
local function lazy_ui_select()
  local fallback = vim.ui.select
  local function wrapper(items, opts, on_choice)
    pcall(function()
      fzf().register_ui_select()
    end)
    local current = vim.ui.select
    if current == wrapper then
      return fallback(items, opts, on_choice)
    end
    return current(items, opts, on_choice)
  end
  vim.ui.select = wrapper
end
lazy_ui_select()

map("n", "<leader>ff", picker("files"), { desc = "Find files" })
map("n", "<leader>fg", picker("live_grep"), { desc = "Live grep" })
map("n", "<leader>fb", picker("buffers"), { desc = "Buffers" })
map("n", "<leader>fh", picker("help_tags"), { desc = "Help tags" })
map("n", "<leader>fs", picker("lsp_document_symbols"), { desc = "Symbols (document)" })
map("n", "<leader>fr", picker("oldfiles"), { desc = "Recent files" })
map("n", "<leader>xd", picker("diagnostics_document"), { desc = "Diagnostics (buffer)" })
map("n", "<leader>xD", picker("diagnostics_workspace"), { desc = "Diagnostics (workspace)" })

-- colorscheme picker: applies the theme, and only then remembers it in
-- .last_theme (theme.set refuses to save a scheme that failed to load)
map("n", "<leader>ft", function()
  local themes = require("plugins.themes")
  fzf().fzf_exec(themes.available(), {
    prompt = "Colorscheme> ",
    actions = {
      ["default"] = function(selected)
        local name = selected and selected[1]
        if not name then
          return
        end
        if not require("theme").set(name) then
          local hint = name == "pywal16" and " (needs a pywal palette: ~/.cache/wal/colors-wal.vim)" or ""
          vim.notify("Could not load colorscheme " .. name .. hint, vim.log.levels.WARN)
        end
      end,
    },
  })
end, { desc = "Themes" })

-- Project-wide search *and replace* (fzf-lua only finds). Configured on first
-- use so the module is not loaded at startup.
local grug_ready = false
local function grug(prefills)
  local gf = require("grug-far")
  if not grug_ready then
    grug_ready = true
    gf.setup({})
  end
  gf.open(prefills and { prefills = prefills } or nil)
end

map("n", "<leader>sr", function()
  grug()
end, { desc = "Search & replace (project)" })
map("n", "<leader>sw", function()
  grug({ search = vim.fn.expand("<cword>") })
end, { desc = "Search & replace current word" })

-- oil: the filesystem as a buffer. `-` keeps its old meaning. oil creates the
-- `:Oil` command inside setup(), so this one cannot be deferred.
require("oil").setup({
  default_file_explorer = true,
  columns = { "icon" },
  view_options = { show_hidden = true },
  float = { padding = 2, max_width = 0.8, max_height = 0.8, border = "rounded" },
  keymaps = { ["<C-h>"] = false, ["<C-l>"] = false },
})

-- `<leader>e` opens where you actually are: the directory of the file in the
-- current buffer, not the directory nvim was started in. Falls back to the
-- working directory for unnamed buffers (dashboard, quickfix, a new file).
local function oil_here()
  local name = vim.api.nvim_buf_get_name(0)
  local dir = name ~= "" and vim.fs.dirname(name) or nil
  if not dir or vim.fn.isdirectory(dir) == 0 then
    dir = vim.fn.getcwd()
  end
  require("oil").open(dir)
end

map("n", "-", "<cmd>Oil<cr>", { desc = "Open parent directory" })
map("n", "<leader>e", oil_here, { desc = "Explorer (current file's directory)" })
map("n", "<leader>E", function()
  require("oil").open(vim.fn.getcwd())
end, { desc = "Explorer (working directory)" })
