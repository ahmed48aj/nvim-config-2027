-- Resolve a tool by name: PATH first, then the one directory that still holds
-- something pacman does not package.
--
-- After the 2026-11 migration everything the config calls comes from /usr/bin
-- (lua-language-server, pyright-langserver, rust-analyzer, clangd, gopls,
-- typescript-language-server, stylua, ruff, tree-sitter). Only jdtls is left in
-- mason, because it was dropped from the Arch repos.
local mason = vim.fn.expand("~/.local/share/nvim/mason/bin") .. "/"

return function(name)
  if vim.fn.executable(name) == 1 then
    return name
  end
  if vim.fn.executable(mason .. name) == 1 then
    return mason .. name
  end
  return nil
end
