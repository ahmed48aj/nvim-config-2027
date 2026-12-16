# Neovim

Neovim 0.12's own plugin manager (`vim.pack`), native LSP, no distribution.
45 repos: 33 plugins and the 12 colorschemes that survived from the old setup.
Design and decisions: `docs/specs/2026-11-15-nvim-lite-design.md`.

- Leader: `<Space>` — Local leader: `\`
- Startup: ~50 ms headless (was 97 ms with 72 plugins)
- Plugins install to `~/.local/share/nvim/site/pack/core/opt`, pinned by
  `nvim-pack-lock.json` (committed).

## Global

| Key | Action |
| --- | --- |
| `<Esc>` | Clear search highlight |
| `jk` (insert) | Exit insert mode |
| `<S-l>` / `<S-h>` | Next / previous buffer |
| `<leader>gg` | Lazygit in a scratch tab |
| `<leader>t` | Floating terminal |
| `<leader>r` | Run current file in a floating terminal |
| `<A-h/j/k/l>` | Move line (normal) or selection (visual) |

## Running code

`<leader>r` writes the buffer if it changed, then opens a floating terminal
titled with the command it is running. Commands come from the filetype:
`python3`, `lua`, `node`, `bun`/`tsx`, `go run`, `cargo run`, `gcc`/`g++` plus
run, `bash`, `ruby`, and `php`. Go and Rust look upward for `go.mod` or
`Cargo.toml` and start there. An unknown filetype is run directly if the file
is executable. Close the terminal with `<C-\><C-n>:q<CR>`.

## Top bar (file path)

A winbar at the top of each window shows the current file's path: relative to
your working directory inside a project, `~/…` for files outside it. The
directory is muted, the filename uses the `WinBar` highlight, and the bar hides
itself in buffers with no file (terminal, help, quickfix, oil). When a language
server supports document symbols, `nvim-navic` appends breadcrumbs
(`file › class › function › …`), updated as the cursor moves.

## Brackets and guides (VSCode-like)

- `rainbow-delimiters.nvim` colours nested `()[]{}` in cycling tones (treesitter,
  no setup needed; it follows whichever treesitter parser the buffer uses).
- `vim-matchup` lights **both** braces/brackets around the cursor, including on
  an empty line inside a pair, after a short pause. It also improves `%` for
  language keywords. Both braces use the theme's `MatchParen` highlight.
- The active indent guide is bright: `mini.indentscope`'s symbol is linked to
  `DiagnosticHint` after every colorscheme change, so it stays visible in all
  12 themes (including `ryoku`).
- The cursor is a thin I-beam in insert mode but a block in normal/visual (and
  an underline in replace/operator-pending), so the mode is obvious at a glance.

## Cursor word and scrollbar

- `vim-illuminate` underlines every occurrence of the word under the cursor.
  It uses LSP references first, then treesitter and regex for buffers with no
  server, and stays out of oil, help and undo-tree.
- `satellite.nvim` draws a slim right-edge scrollbar with small marks for
  diagnostics, git hunks, search results and quickfix entries. It only appears
  when a buffer is taller than its window, and inherits the active theme.

## Sticky context

`nvim-treesitter-context` pins the enclosing function/class at the top of a
window when you scroll deep inside a block. It is capped at three lines and
hides line numbers so it reads like a quiet extension of the code.
`:TSContext toggle` turns it off.

## Tab out of brackets (tabout.nvim)

`<Tab>` / `<S-Tab>` jump past the closing bracket or quote when the cursor is
inside a pair (works wherever a treesitter parser is installed). blink.cmp keeps
priority for its completion menu and snippet jumps, then falls back to tabout.

## Inline colour swatches (colorizer.lua)

Hex, `rgb()`, `hsl()` and CSS colour literals are painted with their actual
colour in every buffer. `<leader>uc` toggles the swatches for the current
buffer; `:ColorizerAttachToBuffer` / `:ColorizerDetachFromBuffer` do the same by
command.

## Comments (Comment.nvim)

| Key | Action |
| --- | --- |
| `gcc` | Toggle comment on the current line |
| `gbc` | Toggle a block comment on the current line |
| `gc` + motion | Comment the text a motion covers |
| Visual `gc` / `gb` | Comment the selection linewise / blockwise |
| `gco` / `gcO` / `gcA` | New comment below / above / at end of line |

## Toggles

| Key | Action |
| --- | --- |
| `<leader>uT` | Transparent backgrounds (persisted) |
| `<leader>uh` | Inlay hints (types in Rust/TS/Go) |
| `<leader>us` | Spell check for this buffer |
| `<leader>uU` | Undo tree (every branch `u` has taken) |

Spell is on automatically in markdown, gitcommit, text and tex buffers, so
`<leader>us` is only needed to turn it on somewhere else or off again.

## Windows

| Key | Action |
| --- | --- |
| `<C-h>` `<C-j>` `<C-k>` `<C-l>` | Move between windows |
| `<C-Up>` / `<C-Down>` | Grow / shrink height |
| `<C-Left>` / `<C-Right>` | Shrink / grow width |

## Files and search (fzf-lua)

| Key | Action |
| --- | --- |
| `<leader>ff` | Find files |
| `<leader>fg` | Live grep |
| `<leader>fb` | Open buffers |
| `<leader>fh` | Help tags |
| `<leader>fs` | Symbols (current buffer) |
| `<leader>fr` | Recent files |
| `<leader>ft` | Colorschemes (persisted in `.last_theme`) |
| `<C-j>` / `<C-k>` (in picker) | Next / previous item |

Search and replace across the project is grug-far, not fzf: fzf-lua finds,
grug-far rewrites.

Picking a colorscheme applies it first and only then writes `.last_theme`, so a
scheme that cannot load is never saved for the next startup. `pywal16` is the one
that can fail: it reads a palette generated by pywal
(`~/.cache/wal/colors-wal.vim`), which is not present unless you use pywal.

### Following the desktop theme

`ryoku` (the default) is the one theme that follows your Ryoku desktop exactly.
It reads `~/.cache/ryoku/colors.json` — the palette matugen writes when the
wallpaper or theme changes — and paints Neovim from those same colours. While
`ryoku` is active a small watcher checks that file on focus and every 2 seconds,
so a desktop theme change shows up even if Neovim stays focused.

Any other theme is a plain manual choice: pick it with `<Space>ft` and sync
stops, so you get that colorscheme's own colours. Pick `ryoku` again and it
resumes following the desktop. This also works with `:colorscheme`.

`tokyonight-*` keeps its older behaviour of being tinted from the same palette;
the other eleven themes are static.

| Key | Action |
| --- | --- |
| `<leader>sr` | Search & replace across the project |
| `<leader>sw` | Same, prefilled with the word under the cursor |

Type the pattern, Tab to the replacement, `<localleader>r` to replace. Files
are written to disk, so `u` in the edited buffer is the undo path.

## Flash navigation (flash.nvim)

| Key | Action |
| --- | --- |
| `s` | Labelled jump with a typed pattern |
| `S` | Choose a treesitter node around the cursor |
| `r` (operator-pending) | Run an operator at a remote flash target |
| `R` (operator/visual) | Treesitter-search with labels |
| `<C-s>` (command-line) | Toggle labels while typing `/` search |

`f`, `F`, `t` and `T` also get flash's labelled, multi-line motions.

## Diagnostics

The full message is shown as virtual lines on the line the cursor is on; every
other line gets only a short marker, so a noisy file stays readable. Both
handlers skip each other's lines and never stack up.

| Key | Action |
| --- | --- |
| `<leader>cd` | Diagnostic under the cursor, in a float |
| `]d` / `[d` | Next / previous diagnostic, message in a float |
| `<leader>xd` | Diagnostics for the buffer |
| `<leader>xD` | Diagnostics for the workspace |

## Git hunks (gitsigns, buffer-local)

| Key | Action |
| --- | --- |
| `]c` / `[c` | Next / previous hunk |
| `<leader>gp` | Preview the hunk |
| `<leader>gs` | Stage the hunk (works in visual mode too) |
| `<leader>gr` | Reset the hunk (works in visual mode too) |
| `<leader>gS` | Stage the whole buffer |
| `<leader>gu` | Undo the last stage |
| `<leader>gb` | Blame the current line |
| `<leader>gd` | Diff this file against the index |
| `<leader>gD` | Diff this file against the last commit |

## Filesystem (oil)

| Key | Action |
| --- | --- |
| `-` | Open the current file's directory |
| `<leader>e` | Explorer at the current file's directory |
| `<leader>E` | Explorer at the working directory |

Edits are written to disk with `:write`, exactly like a normal buffer.

## Pinned files (harpoon)

| Key | Action |
| --- | --- |
| `<leader>a` | Pin the current file |
| `<C-e>` | Toggle the pinned-file menu |
| `<C-1>` … `<C-4>` | Jump to pinned file 1–4 |
| `<C-S-P>` / `<C-S-N>` | Previous / next pinned file |

## LSP (buffer-local, after a server attaches)

| Key | Action |
| --- | --- |
| `gd` | Go to definition |
| `gr` | Go to references |
| `gI` | Go to implementation |
| `K` | Hover documentation |
| `<leader>cr` | Rename symbol |
| `<leader>ca` | Code action |
| `<leader>cf` | Format buffer |
| `<leader>ci` | Incoming calls |

Format-on-save runs conform (stylua, ruff, clang-format) and falls back to the
language server. Servers: `lua_ls`, `pyright`, `rust_analyzer`, `gopls`,
`ts_ls`, `clangd`, `jdtls`.

Inlay hints are restyled on every colorscheme to a muted blend of the theme's
normal text, with no background or italics, so they stay readable without
competing with code. `<leader>uh` toggles them.

Code actions with several candidates use the same rounded fuzzy picker as the
search commands: `vim.ui.select` is routed through fzf-lua, loaded the first time
a prompt opens rather than at startup.

## Completion (blink.cmp, insert and cmdline)

| Key | Action |
| --- | --- |
| `<C-space>` | Show the menu (and docs) on demand |
| `<C-n>` / `<C-p>` or `<Down>` / `<Up>` | Next / previous item |
| `<C-y>` | Accept the selected item |
| `<C-e>` | Cancel and close the menu |
| `<C-k>` | Signature help |
| `<C-b>` / `<C-f>` | Scroll the documentation float |
| `<Tab>` / `<S-Tab>` | Jump between snippet placeholders |

Items come from the language server, the filesystem for paths, buffer words
(only from 3 characters, or every buffer looks like a completion source), and
snippets. Snippets come from friendly-snippets plus whatever the server offers;
accepting one expands through `vim.snippet`.

`lua_ls` is given `$VIMRUNTIME` as a library, so `vim.` completes the real
Neovim API with signatures and docs (`vim.api.nvim_buf_get_lines`, `vim.keymap.set`, …)
instead of nothing. The first Lua completion takes ~3 s after opening a Lua file
while lua_ls indexes the runtime; after that it is instant.

First completion per language, measured on this machine: C 0.0 s, Python 0.4 s,
Go 0.4 s, TypeScript 0.6 s, Lua ~2.8 s, Rust 2.4 s, Java 4.1 s (jdtls indexes the
JDK on its first run). Rust also completes in a loose `.rs` file with no Cargo
project — `detachedFiles` is filled from the file's directory, since
rust-analyzer otherwise ignores files that belong to no crate.

The menu, documentation float and signature help all use rounded borders and the
menu shows which source an item came from.

## Statusline

| Key | Action |
| --- | --- |
| `<leader>fL` | Pick lualine theme |
| `<leader>fl` | Next lualine theme |

## Commands

| Command | Action |
| --- | --- |
| `:LspStatus` | Which language servers are ready, which are missing |
| `:TSEnsure` | Install the treesitter parser list |
| `:checkhealth` | Diagnostics, including `vim.pack` and `blink.cmp` |

## Treesitter

`:TSEnsure` installs the parser list (lua, vim, bash, python, rust, go,
typescript/tsx, c/cpp, java, kotlin, markdown, json, yaml, toml, html, css,
regex). Nothing is downloaded at startup.

## Notes

- `/` and `:s` are case-insensitive until an uppercase letter is typed
  (`ignorecase` + `smartcase`), and `:%s/foo/bar/` previews every change in a
  split while it is being typed (`inccommand=split`).
- Smooth scrolling (`mini.animate`), indent guides (`mini.indentscope`),
  line/selection moving (`mini.move`), `TODO`/`FIXME`/`HACK` highlights
  (`mini.hipatterns`) and inline colour swatches (`colorizer.lua`) are always on.
  If cursor animation ever feels laggy, disable it in `lua/plugins/polish.lua`.
- Yanking writes to the system clipboard and pasting reads from it
  (`clipboard=unnamedplus`) when a Wayland/X11 clipboard tool exists and the
  session is not over SSH.
- Every tool is a system package now (`lua-language-server`, `pyright`,
  `rust-analyzer`, `clangd`, `gopls`, `typescript-language-server`, `stylua`,
  `ruff`, `tree-sitter-cli`). `bin.lua` still falls back to
  `~/.local/share/nvim/mason/bin`, which holds only `jdtls` — it is no longer
  packaged in the Arch repos.
- All seven servers are ready: `lua_ls`, `pyright`, `rust_analyzer`, `gopls`,
  `ts_ls`, `clangd`, `jdtls`. `gopls` and `typescript-language-server` came from
  pacman, so PATH wins over the mason copies. `:LspStatus` reports readiness;
  nothing is printed at startup.
- The old LazyVim setup is in this repository at commit `d800fc0`, and in
  `~/backups/nvim/2026-11-15/` (see `RESTORE.md` there).
