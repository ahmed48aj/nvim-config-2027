-- Code: completion, git hunks, formatting.
require("blink.cmp").setup({
  keymap = {
    preset = "default",
    -- tabout maps <Tab> first (polish.lua); fall back to it instead of a plain
    -- tab once snippets are done, so Tab still jumps out of brackets.
    ["<Tab>"] = { "snippet_forward", "fallback_to_mappings" },
    ["<S-Tab>"] = { "snippet_backward", "fallback_to_mappings" },
  },
  appearance = { nerd_font_variant = "mono" },
  completion = {
    documentation = {
      auto_show = true,
      auto_show_delay_ms = 200,
      window = { border = "rounded" },
    },
    menu = {
      border = "rounded",
      draw = {
        -- label, then where it came from (LSP / buffer / path / snippet)
        columns = { { "kind_icon" }, { "label", "label_description", gap = 1 }, { "source_name" } },
      },
    },
    ghost_text = { enabled = false },
  },
  sources = {
    default = { "lsp", "path", "snippets", "buffer" },
    providers = {
      -- buffer words are frequent but rarely what you want before 3 characters
      buffer = { min_keyword_length = 3 },
    },
  },
  snippets = { preset = "default" }, -- vim.snippet, no snippet engine
  -- The native matcher is built (see :BlinkCmp build); if a future update wipes
  -- it, degrade to Lua silently instead of a warning that stops startup.
  fuzzy = { implementation = "prefer_rust" },
  signature = { enabled = true, window = { border = "rounded" } },
})

-- Soft underline on every occurrence of the word under the cursor. LSP first
-- (real references), treesitter and regex as fallbacks for files with no server.
require("illuminate").configure({
  providers = { "lsp", "treesitter", "regex" },
  delay = 120,
  filetypes_denylist = { "dirbuf", "dirvish", "fugitive", "oil", "undotree", "help" },
})

require("gitsigns").setup({
  signs = {
    add = { text = "▎" },
    change = { text = "▎" },
    delete = { text = "" },
    topdelete = { text = "" },
    changedelete = { text = "▎" },
  },
  on_attach = function(bufnr)
    local gs = require("gitsigns")
    local map = function(mode, lhs, rhs, desc)
      vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, desc = desc })
    end

    map("n", "]c", function()
      gs.nav_hunk("next")
    end, "Next hunk")
    map("n", "[c", function()
      gs.nav_hunk("prev")
    end, "Previous hunk")

    map("n", "<leader>gp", gs.preview_hunk, "Preview hunk")
    map("n", "<leader>gs", gs.stage_hunk, "Stage hunk")
    map("v", "<leader>gs", function()
      gs.stage_hunk({ vim.fn.line("."), vim.fn.line("v") })
    end, "Stage selection")
    map("n", "<leader>gr", gs.reset_hunk, "Reset hunk")
    map("v", "<leader>gr", function()
      gs.reset_hunk({ vim.fn.line("."), vim.fn.line("v") })
    end, "Reset selection")
    map("n", "<leader>gS", gs.stage_buffer, "Stage buffer")
    map("n", "<leader>gu", gs.undo_stage_hunk, "Undo stage")
    map("n", "<leader>gb", function()
      gs.blame_line({ full = true })
    end, "Blame line")
    map("n", "<leader>gd", gs.diffthis, "Diff this file")
    map("n", "<leader>gD", function()
      gs.diffthis("~")
    end, "Diff against last commit")
  end,
})

require("conform").setup({
  notify_on_error = false,
  default_format_opts = { timeout_ms = 1000, lsp_format = "fallback" },
  formatters_by_ft = {
    lua = { "stylua" },
    python = { "ruff_format", "ruff_fix" },
    c = { "clang_format" },
    cpp = { "clang_format" },
    -- everything else goes through its language server
  },
  formatters = {
    ruff_format = { command = require("bin")("ruff") or "ruff" },
    ruff_fix = { command = require("bin")("ruff") or "ruff" },
    stylua = { command = require("bin")("stylua") or "stylua" },
  },
})

vim.api.nvim_create_autocmd("BufWritePre", {
  group = vim.api.nvim_create_augroup("nvim-lite-format", { clear = true }),
  callback = function(args)
    require("conform").format({ bufnr = args.buf, async = false, timeout_ms = 1000, lsp_format = "fallback" })
  end,
})
