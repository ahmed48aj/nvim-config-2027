-- Every plugin, in one list. Installed into ~/.local/share/nvim/site/pack/core/opt
-- and recorded in nvim-pack-lock.json (commit that file, it is the pinning).
local gh = function(repo)
  return "https://github.com/" .. repo
end

vim.pack.add({
  -- interface
  { src = gh("nvim-lualine/lualine.nvim") },
  { src = gh("folke/which-key.nvim") },
  { src = gh("echasnovski/mini.icons") },

  -- editing
  { src = gh("andymass/vim-matchup") },
  { src = gh("HiPhish/rainbow-delimiters.nvim") },
  { src = gh("abecodes/tabout.nvim") },
  { src = gh("numToStr/Comment.nvim") },
  { src = gh("echasnovski/mini.ai") },
  { src = gh("echasnovski/mini.move") },
  { src = gh("echasnovski/mini.pairs") },
  { src = gh("echasnovski/mini.surround") },
  { src = gh("nvim-treesitter/nvim-treesitter"), version = "main" },
  { src = gh("nvim-treesitter/nvim-treesitter-context") },
  { src = gh("nvim-treesitter/nvim-treesitter-textobjects"), version = "main" },
  -- plain JSON snippet data (for/class/main and friends); blink reads it lazily
  { src = gh("rafamadriz/friendly-snippets") },

  -- polish
  { src = gh("norcalli/nvim-colorizer.lua") },
  { src = gh("echasnovski/mini.animate") },
  { src = gh("echasnovski/mini.indentscope") },
  { src = gh("echasnovski/mini.hipatterns") },
  { src = gh("mbbill/undotree") },

  -- finding and browsing
  { src = gh("ibhagwan/fzf-lua") },
  { src = gh("folke/flash.nvim") },
  { src = gh("MagicDuck/grug-far.nvim") },
  { src = gh("stevearc/oil.nvim") },
  { src = gh("ThePrimeagen/harpoon"), version = "harpoon2" },
  { src = gh("nvim-lua/plenary.nvim") },

  -- code
  { src = gh("saghen/blink.lib") }, -- blink.cmp v2's Rust matcher, shipped separately
  { src = gh("saghen/blink.cmp") },
  { src = gh("lewis6991/gitsigns.nvim") },
  { src = gh("RRethy/vim-illuminate") },
  { src = gh("lewis6991/satellite.nvim") },
  { src = gh("SmiteshP/nvim-navic") },
  { src = gh("stevearc/conform.nvim") },

  -- colorschemes (runtimepath only; sourced when selected)
  { src = gh("folke/tokyonight.nvim") },
  { src = gh("catppuccin/nvim"), name = "catppuccin" },
  { src = gh("rebelot/kanagawa.nvim") },
  { src = gh("craftzdog/solarized-osaka.nvim") },
  { src = gh("savq/melange-nvim") },
  { src = gh("maxmx03/fluoromachine.nvim") },
  { src = gh("xero/miasma.nvim") },
  { src = gh("ellisonleao/gruvbox.nvim"), name = "gruvbox" },
  { src = gh("luisiacc/gruvbox-baby") },
  { src = gh("tjdevries/colorbuddy.nvim") },
  { src = gh("lmarburger/vim-vividchalk") },
  { src = gh("uZer/pywal16.nvim"), name = "pywal16" },
}, { confirm = false, load = true })

require("plugins.themes")
require("plugins.ui")
require("plugins.edit")
require("plugins.polish")
require("plugins.find")
require("plugins.pin")
require("plugins.code")
