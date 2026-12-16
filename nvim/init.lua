-- nvim-lite: Neovim 0.12's own plugin manager, no distribution.
-- Design: docs/specs/2026-11-15-nvim-lite-design.md

-- Byte-compiled module cache. Has to be first: every `require` below is a hit.
vim.loader.enable()

vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

require("options")
require("plugins") -- vim.pack.add of every repo, then each plugin's setup
require("theme") -- saved colorscheme + the Ryoku wallpaper tint
require("transparency") -- persisted on/off, <leader>uT
require("keymaps")
require("lsp")
