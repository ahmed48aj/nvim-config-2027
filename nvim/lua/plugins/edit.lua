-- Editing: text objects, pairs, surround, comments and treesitter.
local M = {}

-- Comment.nvim: gcc / gbc for lines, gc over a motion or in visual mode.
require("Comment").setup({})

require("mini.ai").setup({})
-- Alt+h/j/k/l moves the current line (normal) or selection (visual), reindenting.
require("mini.move").setup({})
require("mini.pairs").setup({})
require("mini.surround").setup({})

require("nvim-treesitter").setup({})

local textobjects = {
  select = { lookahead = true },
  move = { set_jumps = true },
}
pcall(require("nvim-treesitter-textobjects").setup, textobjects)

-- Highlight and indent from treesitter wherever a parser exists.
vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("nvim-lite-treesitter", { clear = true }),
  callback = function(args)
    pcall(vim.treesitter.start, args.buf)
  end,
})

-- Text objects on the treesitter captures, LazyVim's keys.
local function select(capture, mode)
  return function()
    require("nvim-treesitter-textobjects.select").select_textobject(capture, mode or "textobjects")
  end
end

local function move(fn, capture)
  return function()
    require("nvim-treesitter-textobjects.move")[fn](capture, "textobjects")
  end
end

local sels = {
  ["af"] = "@function.outer",
  ["if"] = "@function.inner",
  ["ac"] = "@class.outer",
  ["ic"] = "@class.inner",
  ["aa"] = "@parameter.outer",
  ["ia"] = "@parameter.inner",
  ["al"] = "@loop.outer",
  ["il"] = "@loop.inner",
}
for key, capture in pairs(sels) do
  vim.keymap.set({ "x", "o" }, key, select(capture), { desc = "Select " .. capture })
end

local moves = {
  ["]f"] = { "goto_next_start", "@function.outer" },
  ["[f"] = { "goto_previous_start", "@function.outer" },
  ["]c"] = { "goto_next_start", "@class.outer" },
  ["[c"] = { "goto_previous_start", "@class.outer" },
  ["]]"] = { "goto_next_start", "@class.outer" },
  ["[["] = { "goto_previous_start", "@class.outer" },
}
for key, spec in pairs(moves) do
  vim.keymap.set({ "n", "x", "o" }, key, move(spec[1], spec[2]), { desc = "Move " .. key })
end

-- Parsers are installed once, by hand: `:TSEnsure` or the setup step. Nothing
-- downloads behind your back at startup.
M.parsers = {
  "lua",
  "vim",
  "vimdoc",
  "query",
  "bash",
  "python",
  "rust",
  "go",
  "typescript",
  "tsx",
  "javascript",
  "c",
  "cpp",
  "java",
  "kotlin",
  "markdown",
  "markdown_inline",
  "json",
  "yaml",
  "toml",
  "html",
  "css",
  "regex",
}

-- Compiling needs the tree-sitter CLI, which the mason dir may hold without
-- being on PATH. Borrow it for the duration of the install, then give PATH back.
vim.api.nvim_create_user_command("TSEnsure", function()
  local mason = vim.fn.expand("~/.local/share/nvim/mason/bin")
  local path = vim.env.PATH
  if vim.fn.executable("tree-sitter") ~= 1 and vim.fn.executable(mason .. "/tree-sitter") == 1 then
    vim.env.PATH = mason .. ":" .. (path or "")
  end

  local ok, err = pcall(function()
    require("nvim-treesitter").install(M.parsers):wait(300000)
  end)

  vim.env.PATH = path
  local installed = require("nvim-treesitter.config").get_installed("parsers")
  if not ok then
    vim.notify("treesitter: " .. tostring(err), vim.log.levels.ERROR)
  end
  print(("treesitter: %d parsers installed"):format(#installed))
end, { desc = "Install the parser list" })

return M
