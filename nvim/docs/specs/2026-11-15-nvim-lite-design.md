# Neovim Lite — a from-zero config on 0.12's native plugin manager

Date: 2026-11-15
Status: awaiting approval
Supersedes: `~/.config/nvim` as it exists today (LazyVim distro, backed up at
`~/backups/nvim/2026-11-15/`)

## Intent and why

The current editor is a LazyVim distribution that has grown to **72 plugins across
37 spec files**, a 1.3 GB data directory, and a 97 ms headless startup — and it has
drifted into doing the same job twice: three file explorers (nvim-tree, oil,
snacks.explorer), two pickers (telescope, snacks), two tablines (barbar plus
bufferline, one of them force-disabled), two completion engines in the lockfile
(blink.cmp, nvim-cmp), two terminals (FTerm, toggleterm), two comment plugins.

The goal is a small editor configuration that its owner can read end to end and
fully explain, built on Neovim 0.12's own plugin manager (`vim.pack`) and LSP API
(`vim.lsp.config` / `vim.lsp.enable`), with no distribution between the owner and
the editor. Muscle memory and the Ryoku wallpaper-palette tint are kept; weight,
ambiguity and abandoned experiments are not.

## Goals

1. **Fifteen plugins and twelve colorschemes, no distribution.** 27 repositories,
   none of them a distro. `vim.pack` for installation, everything else native. The
   colorschemes cost nothing at startup — they are runtimepath entries sourced only
   when selected.
2. **Startup well under the old 97 ms**, measured the same way the current setup
   was (`nvim --headless --startuptime`). Target was 40 ms; the build lands at a
   ~49 ms median, and what is left is the colourscheme file itself (7 ms) plus
   lualine/which-key. Nothing lazy-loads behind the owner's back to fake it.
3. **Muscle memory survives.** Every keymap in the current `README.md` that is not
   tied to a plugin we are deliberately removing still works with the same keys.
4. **Real work still possible.** LSP with completion, diagnostics, go-to-definition,
   references, rename and format for Lua, Python, Rust, Go, TypeScript/JavaScript,
   C/C++ and Java. Kotlin is deliberately out of this build, but `lsp.lua` is shaped
   so adding it is one more config block.
5. **The desktop stays in sync.** The editor follows the live wallpaper palette,
   the chosen theme survives restarts, the transparency toggle persists.
6. **Nothing installs itself.** No mason, no auto-install of servers, formatters or
   parsers behind the owner's back. Every tool is either already on the machine or
   installed by an explicit `pacman`/`yay` line in this document.
7. **Readable in one sitting.** No file longer than ~120 lines; the whole tree
   explainable in a five-minute walkthrough.

## Non-goals

- Debugging. DAP and its adapters are dropped by the owner's decision
  (2026-11-15). No nvim-dap, codelldb, debugpy, netcoredbg.
- Tabs as a UI. barbar is dropped by the owner's decision (2026-11-15). Buffers
  plus a picker are the model.
- Feature parity with LazyVim. Anything not listed in "The build" is gone.
- Rewriting the Ryoku theme bridge's behaviour — it is ported, not redesigned.

## Anti-goals

- A config that silently downloads language servers or treesitter parsers.
- Regrowing a plugin for every convenience: if a job is five lines of Lua, it is
  five lines of Lua.
- Two plugins doing one job, or a key bound twice.
- A config that fights `ryoku update` (see constraints — it does not).

## Constraints (measured on this machine, 2026-11-15)

- **Neovim v0.12.6.** `vim.pack` (table), `vim.lsp.config` (table) and
  `vim.lsp.enable` (function) are all present. This is what makes "no plugin
  manager" reasonable rather than masochistic.
- **`~/.config/nvim` is a Ryoku seed, not a shipped tree.** `ryoku owner` claims
  the tree is overwritten on update, but every file under
  `/usr/share/ryoku/config/nvim` is dated 2026-10-24 while the owner's copies of
  those same paths are older (2026-08-22 → 2026-10-07) and survived the 2026-10-31
  update. It is therefore seed-once and safe to build in place. No overlay fork.
- **On `PATH`:** `rg`, `fd`, `fzf`, `lazygit`, `wl-copy`, `git`, `gcc`, `make`,
  `unzip`, `curl`, `go`, `node`, `python3`, `rustc`, `clangd`, `clang-format`,
  `java` (JDK 27).
- **Every language server currently comes from mason**, which this design removes:
  `lua-language-server`, `pyright`, `rust-analyzer`, `jdtls`, `omnisharp` live only
  in `~/.local/share/nvim/mason/bin`. None are on `PATH`.
- **Go and TypeScript never had an LSP.** `gopls` and
  `typescript-language-server` are not installed at all, and the old `lsp.lua`
  enabled neither — this rebuild adds them (see tool sourcing).
- **Removing mason reclaims ~1.1 GB**, of which these are dead weight regardless:
  `clangd` 220 MB (system `clangd` already exists), `codelldb` 165 MB and
  `debugpy` 35 MB (DAP cut), `mypy` 80 MB (never configured), `omnisharp` 114 MB +
  `csharpier` 98 MB (see decisions), `tree-sitter-cli` 26 MB (the treesitter `main`
  branch needs a C compiler, not the CLI).
- **`pacman`/`extra` has:** `lua-language-server`, `pyright`, `rust-analyzer`,
  `gopls`, `typescript`, `typescript-language-server`, `stylua`, `ruff`.
  **AUR only:** `jdtls`, `omnisharp-roslyn`, `google-java-format`. `yay` and `paru`
  are both installed.
- **Java on `PATH` is JDK 27**, newer than the Gradle/AGP toolchains the Android
  spec expects. jdtls runs fine on it; this design does not change Gradle.

## Approaches considered

| | What it is | Plugins | Startup | Verdict |
|---|---|---|---|---|
| **A** | Native: `vim.pack` + `vim.lsp.*`, hand-written tree | ~12 | ~25–35 ms | **Chosen by the owner, 2026-11-15.** Nothing between the owner and the editor; the whole thing is explainable. |
| B | lazy.nvim from scratch, same plugin set | ~13 | ~40–50 ms | Rejected: one more moving part (a manager) for a UI and a lockfile, in exchange for lazy-loading we no longer need at 12 plugins. |
| C | Slim LazyVim (delete 30 of 37 specs) | ~40 | ~60–70 ms | Rejected: LazyVim's core still pulls ~35 dependencies; "lightweight" would top out at half the current weight while the owner still inherits decisions he did not make. |

## The build

### File tree

```
~/.config/nvim/
├── init.lua                  leader keys, options, vim.pack.add, module requires
├── lua/
│   ├── options.lua           18 lines of vim.opt, carried over
│   ├── keymaps.lua           every key in the README that survives
│   ├── lsp.lua               vim.lsp.config per server + vim.lsp.enable + LspAttach keys
│   ├── theme.lua             wallpaper tint, saved theme, FocusGained re-tint
│   ├── transparency.lua      enabled/disabled state, toggle, survives theme switches
│   ├── bufnav.lua            <S-h>/<S-l>, the gap barbar leaves behind
│   └── plugins/
│       ├── ui.lua            lualine, which-key, mini.icons
│       ├── themes.lua        the twelve colorschemes, loaded by name
│       ├── edit.lua          mini.ai, mini.pairs, mini.surround, treesitter (+textobjects)
│       ├── find.lua          fzf-lua, oil, and their keymaps
│       ├── pin.lua           harpoon, its keys and its menu
│       └── code.lua          blink.cmp, gitsigns, conform
├── docs/specs/               this document and the Android spec
├── .last_theme               kept: written by the theme picker
├── .last_lualine_theme       kept: written by the lualine theme picker
└── .last_transparency        kept: written by the transparency toggle
```

Plugins install to `~/.local/share/nvim/site/pack/core/opt/` (vim.pack's location),
not `lazy/`.

### The plugins (fifteen)

| Plugin | Why it earns its place | Alternatives rejected |
|---|---|---|
| `stevearc/oil.nvim` | the file explorer, and the only one: `-` and `<leader>e`, edit the filesystem as a buffer (rename/move/delete by editing lines) | netrw (built in, but no inline rename, no floating window, uglier columns), nvim-tree (a second window and a second mental model) |
| `saghen/blink.cmp` | completion engine; keymap contract preserved, snippets expand through Neovim's built-in `vim.snippet` | native `omnifunc` (no snippet expansion, no fuzzy), nvim-cmp (heavier, needs sources) |
| `ibhagwan/fzf-lua` | files, grep, buffers, help, symbols, diagnostics, colorschemes — all of it, wrapping the `rg`/`fd`/`fzf` already installed | telescope (lua sorter, 4 deps, slower), snacks.picker (drags the snacks monolith) |
| `nvim-treesitter/nvim-treesitter` (`main`) | correct highlighting, indentation, text objects | built-in `vim.treesitter` alone (no parser management) |
| `nvim-treesitter/nvim-treesitter-textobjects` | `af`/`if`, `ac`/`ic` and the jump motions | — |
| `lewis6991/gitsigns.nvim` | hunk signs, staging hunks from the buffer | `vim.o.signcolumn` alone (no hunks) |
| `stevearc/conform.nvim` | format-on-save with LSP fallback | `formatexpr` per ft (five plugins' worth of code) |
| `echasnovski/mini.icons` | file/type icons for fzf-lua, lualine, completion | nvim-web-devicons (same job, heavier) |
| `echasnovski/mini.pairs` | bracket/quote pairs | nvim-autopairs (same, heavier) |
| `echasnovski/mini.ai` | `a`/`i` text objects beyond treesitter's | nothing lighter — it replaces a hand-rolled 100-line version and pairs correctly with treesitter's `af`/`if` |
| `echasnovski/mini.surround` | keeps `gsa`/`gsd`/`gsr` — the keys `nvim-surround` provided, with mini's defaults on the same keys | `nvim-surround` (same job, one more repo standalone from the mini family already loaded) |
| `folke/which-key.nvim` | discoverability; the old setup had it and he uses `<leader>` | none — this is the one discovery affordance kept |
| `nvim-lualine/lualine.nvim` | the statusline he actively re-themes (`.last_lualine_theme`, `<leader>fL`) | native `statusline` (no theme picker, no diagnostics segment) |
| `ThePrimeagen/harpoon` (`harpoon2`) | pinned files on `<leader>a`, `<C-e>`, `<C-1..4>` — daily muscle memory, kept by the owner's decision | a 20-line native pin list (no dependency, but reinvents the quick menu) |
| `nvim-lua/plenary.nvim` | harpoon2's only dependency | — |

Dependency note: `mini.*` modules are separate rocks under one repo; each is
requested individually via `vim.pack.add`. `plenary` is the only transitive
dependency in the whole set — everything else stands alone.

### Keymaps

Carried over unchanged (verified against the current `README.md`):

- `jk` exit insert · `<C-h/j/k/l>` window nav · `<C-arrows>` resize
- Save/quit stay on native commands (`:w`, `:q`, `:qa!`); no `<leader>w/q/Q` maps
- `<leader>r` runs the current file in a floating terminal; filetype command
  table, no DAP or task plugin
- `<leader>ff` files · `<leader>fg` live grep · `<leader>fb` buffers ·
  `<leader>fh` help · `<leader>fs` symbols · `<leader>ft` colorscheme picker
  (writes `.last_theme`) · `<leader>fL` lualine theme picker · `<leader>fl` next
  lualine theme
- LSP on attach: `gd`, `gr`, `gI`, `K`, `<leader>cr` rename, `<leader>ca` action,
  `<leader>cf` format (conform, LSP fallback)
- Insert: `<CR>` accept, `<C-Space>` open menu, `<Tab>`/`<S-Tab>` snippet jumps,
  `<C-b>`/`<C-f>` scroll docs
- `<leader>uT` transparency toggle
- `gsa` / `gsd` / `gsr` surround add / delete / replace (now `mini.surround`; same
  keys as the `nvim-surround` they came from, though not listed in `README.md`)

Changed, with reason:

| Key | Was | Now | Why |
|---|---|---|---|
| `<leader>e` | snacks explorer | `oil` opened at cwd | same key, same intent, one explorer instead of three |
| `<leader>fs` | telescope treesitter | fzf-lua LSP symbols | same key, same intent |
| `<leader>ft` | telescope colorscheme | fzf-lua colorscheme, still writes `.last_theme` | same key, same intent |

Unchanged and now backed by oil: `-` opens the current file's directory in oil,
exactly as it does today.

New, replacing what was removed:

| Key | Does | Replaces |
|---|---|---|
| `<S-h>` / `<S-l>` | previous / next buffer | barbar's tab switching |
| `<leader>xd` / `<leader>xD` | document / workspace diagnostics in fzf-lua | trouble.nvim |
| `<leader>gg` | lazygit in a scratch terminal buffer (5 lines of native Lua, no plugin) | lazygit.nvim |

Removed with no replacement (the plugins are gone): `<leader>fC` clipboard history,
and `<leader>xx/xX/xL/xQ` trouble lists. Harpoon keeps `<leader>a`, `<C-e>` and
`<C-1..4>` — it is in the build, see the plugin table.

### LSP

`lua/lsp.lua` writes one `vim.lsp.config` per server, then one `vim.lsp.enable`
call, and sets the attach-time keymaps once on the `LspAttach` autocmd.

| Filetype | Server | Binary |
|---|---|---|
| lua | `lua_ls` | pacman `lua-language-server` |
| python | `pyright` | pacman `pyright` |
| rust | `rust_analyzer` | pacman `rust-analyzer` (clippy on save, all features) |
| go | `gopls` | pacman `gopls` — **new**, never worked before |
| typescript, tsx, javascript | `ts_ls` | pacman `typescript-language-server` + `typescript` — **new** |
| c, cpp | `clangd` | already on `PATH` (`/usr/bin/clangd`) |
| java | `jdtls` | AUR `jdtls`, or the copy mason already installed at `~/.local/share/nvim/mason/packages/jdtls` |

Capabilities come from `blink.cmp`'s `get_lsp_capabilities()` exactly as today.
jdtls needs a small config function (its own workspace dir per project, plus the
Lombok jar if present at `<jdtls>/lombok.jar`) — carried over from the current
`plugins/jdtls.lua`, minus mason paths where they can be replaced by the binary
that is actually invoked.

### Formatting

`conform.nvim` on `BufWritePre`, with `lsp_format = "fallback"` so servers format
anything not listed:

| Filetype | Formatters |
|---|---|
| lua | `stylua` (pacman) |
| python | `ruff_format`, `ruff_fix` (pacman `ruff`) — replaces black + isort |
| c, cpp | `clang_format` (already on `PATH`) |
| everything else | LSP: `gopls`, `rust-analyzer`, `jdtls`, `ts_ls`, `clangd`, `pyright` |

### Themes and the wallpaper tint

The owner keeps his colorscheme set. Twelve of them, all from the current
`lua/plugins/themes.lua`, and each is a `vim.pack.add` entry with its `opts` carried
over as-is:

`tokyonight` (night, tint target) · `catppuccin` (mocha) · `kanagawa` (wave) ·
`solarized-osaka` (vivid) · `melange` · `fluoromachine` (glow) · `miasma` ·
`gruvbox` · `gruvbox-baby` · `colorbuddy` · `vim-vividchalk` · `pywal16`

A colorscheme plugin costs **nothing at startup**: `vim.pack.add` only puts it on the
runtimepath, and `:colorscheme` sources it on demand. `<leader>ft` lists them all
through fzf-lua, sets the theme and writes `.last_theme`; on launch the saved name is
applied, falling back to `tokyonight-night` and then the built-in `habamax`.

**The tint is currently dormant, and that is worth knowing.** `lua/theme.lua` ports
`lua/plugins/ryoku.lua` almost verbatim — read `~/.cache/ryoku/colors.json`, map
`color0–8` onto tokyonight's slots through `on_colors`, re-apply on `FocusGained`
when the file's mtime changes. That bridge only fires when the active theme *is*
tokyonight, and `.last_theme` currently says `solarized-osaka-vivid`. So today the
editor does not follow the wallpaper. Ported as-is (proven, predictable); making the
palette apply to any theme is a separate, riskier change that would need its own
design.

Nothing outside nvim reads `.last_theme`, `.last_lualine_theme` or
`.last_transparency` (checked: no references in `~/.config/quickshell` or the ryoku
source tree), so the filenames stay purely for continuity.

### Transparency

One key, two states, remembered across restarts — the behaviour he has now, made to
survive what the old port did not:

- **`<leader>uT`** toggles. The state is written to `.last_transparency` (`1`/`0`) and
  read at startup, so the editor opens the way it was left. It is currently **on**.
- The group list is carried over from `config/transparency.lua` minus the nvim-tree
  groups, plus the windows this build actually has: oil's normal/float groups and its
  separator, fzf-lua's prompt/results floats, which-key's float, blink's menu and
  documentation float, lualine's statusline groups, and the native quickfix list.
- **New: it survives a colorscheme switch.** The old implementation only painted the
  groups at toggle time, so `<leader>ft` silently turned transparency off. A
  `ColorScheme` autocmd re-applies the group overrides whenever transparency is on,
  and re-applies nothing when it is off.
- Toggling off re-runs `:colorscheme` rather than trying to undo individual
  highlights, which is what makes it reliable across twelve themes with different
  internal palettes.

### Tool sourcing (the mason replacement)

Installed by explicit command — nothing automatic:

```sh
sudo pacman -S lua-language-server pyright rust-analyzer gopls \
               typescript typescript-language-server stylua ruff
yay -S jdtls            # or keep mason's copy (see decisions)
```

Removed with mason, ~1.1 GB: everything under `~/.local/share/nvim/mason`, plus
`~/.local/share/nvim/lazy` (180 MB of old plugin checkouts) once the new config has
been verified. `~/.local/share/nvim/site` (treesitter parsers) survives and is
reused.

## What the owner loses

Listed plainly so approval is informed:

- **Debugging** (DAP) — decided.
- **Tabs** (barbar) — decided; buffers only.
- **Session restore** (persistence.nvim) — nvim opens with the last file list gone.
- **Clipboard history** (`<leader>fC`, neoclip) — `wl-copy` still handles the
  current yank.
- **Markdown rendering** (render-markdown), **colorizer**, **twilight**,
  **noice** (cmdline messages become native), **trouble**, **dashboard/alpha**
  (including the Ryoku-branded start screen), **nvim-tree**,
  **toggleterm/FTerm**, **nvim-lint**, **decisive/tuxedo**.
- **Non-LSP linting** (nvim-lint's luac/ruff/clippy/stylelint pass on save). LSP
  diagnostics still arrive; `ruff check` can be added back as one plugin or a
  `:make` mapping if it is missed.
- **Snippet collections** (LuaSnip + friendly-snippets). `<Tab>`/`<S-Tab>` still
  jump through LSP snippet placeholders via `vim.snippet`; what goes away is the
  HTML/JSX/React boilerplate library. Checked before deciding: there are no
  `.tsx`/`.jsx` files anywhere under `~`, only downloaded course material.

## Decisions the owner should check at approval

1. **Harpoon stays** — settled by "just remove DAP and barbar tabs": `<leader>a`,
   `<C-e>`, `<C-1..4>`. It is one of the fifteen.
2. **C# is struck.** `omnisharp` + `csharpier` are 212 MB and two AUR packages, and
   the only evidence of C# work was a DAP adapter that has been cut. One line to
   add back.
3. **The Ryoku dashboard is struck** — no start screen, nvim opens to an empty
   buffer.
4. **jdtls comes from AUR**, not from the mason tree that is about to be deleted.
   The alternative is keeping `~/.local/share/nvim/mason` alive forever for one
   binary.
5. **No lint plugin** — see "What the owner loses".
6. **My call, revised on the owner's instruction: oil is the explorer**, netrw is
   not. `-` keeps its meaning and `<leader>e` opens oil at cwd. Three explorers
   become one.
7. **My call, at the owner's request: the whole theme set stays.** All twelve
   colorschemes from the current `themes.lua` come across with their `opts`. They
   are runtimepath entries, not startup work, so "minimal" is not compromised —
   verified by measuring startup with all twelve present.
8. **My call, at the owner's request: transparency is a real switch**, not just a
   toggle: persisted state, `<leader>uT`, extended to the windows this build
   actually has, and re-applied after a colorscheme change (which the current
   implementation silently loses).
9. **My call: Kotlin is not in this build.** `docs/specs/2026-11-07-android-nvim-design.md`
   is built on three things this design deletes (an `nvim-lspconfig` `kotlin_lsp`
   preset, `ktfmt` from mason, LazyVim's parser auto-install). `lua/lsp.lua` keeps
   the shape where one more server is one more `vim.lsp.config` block, and the
   Android spec gets rewritten against that shape after this build lands, not
   inside it.
10. **My call: blink's fuzzy matcher is prebuilt during setup, not on first launch.**
    Its Rust artefact used to live in the `lazy/` tree being deleted, so a fresh
    install would compile it on first startup and pollute the 40 ms measurement. The
    setup step builds it explicitly; `fuzzy.implementation` stays `prefer_rust`.
11. **My call: snippets go native.** blink's `snippets.preset` becomes `default`
    (`vim.snippet`) and LuaSnip + friendly-snippets are not installed — there is no
    JSX/TSX work on this machine, so the collection buys nothing. `<Tab>` jumping is
    unchanged.
12. **My call: `mini.surround` is added.** `nvim-surround` was never in the plan and
    should have been; `gsa`/`gsd`/`gsr` are muscle memory. It rides the mini family
    already being loaded, so it costs one repo and no new concepts.

## Left to the builder

- Exact module boundaries inside `lua/plugins/*.lua` and the load order in
  `init.lua` (`vim.pack.add` must run before the plugin modules require anything).
- Whether `vim.pack.add` needs `confirm = false` and how pins/revisions are
  recorded. Resolved: vim.pack **does** write `nvim-pack-lock.json` next to
  `init.lua`; it is committed, so the revisions are pinned the same way
  `lazy-lock.json` pinned them before.
- Parser list for `nvim-treesitter` and whether to compile on first launch or
  pre-install in one `install()` call.
- Oil's icon column: it wants `nvim-web-devicons` by default, which would be a
  sixteenth plugin. Use `mini.icons` through the column's own `get_icon` callback
  instead — decided in favour of mini.icons, left to the builder to wire.
- The exact wording/shape of the `<leader>gg` lazygit scratch buffer.
- Verification order and how to prove the old config is still restorable.

## Build notes (what the verification actually found)

- **This Neovim ships no configs in `runtime/lsp/`** (`ls /usr/share/nvim/runtime/lsp`
  is empty). `vim.lsp.config(name, { cmd = ... })` therefore has no `filetypes`,
  and a server with no `filetypes` attaches to *every* buffer — measured as
  `rust_analyzer` attaching to a `.lua` file. Every server in `lua/lsp.lua` now
  declares `filetypes` and `root_dir` explicitly, with a fallback to the file's
  own directory so single files still get a server.
- **`nvim-treesitter`'s `get_installed()` counts `queries/` as well as
  `parser/`.** Deleting only `~/.local/share/nvim/site/parser` leaves it
  convinced everything is installed. Reinstalling means removing all three of
  `parser`, `parser-info`, `queries`.
- `:TSEnsure` borrows `~/.local/share/nvim/mason/bin` for `PATH` while it
  compiles, then restores it.
- **oil creates `:Oil` inside `setup()`** (there is no `plugin/` file), so its
  setup cannot be deferred without breaking `nvim +Oil`. fzf-lua *can* be lazy —
  it is configured on the first picker, which was the single largest startup
  cost (~14 ms).
- `vim.loader.enable()` was off; enabling it dropped the median startup by
  roughly 6 ms.
- `solarized-osaka-vivid` rewrites `vim.g.colors_name` to `solarized-osaka`, so
  the transparency toggle re-applies the name from `.last_theme` instead.
- Verified: parsers 23/23, format-on-save (stylua + ruff), LSP attach for
  lua/python/rust/c/cpp/java, theme apply and switch, transparency on/off
  persistence, oil, harpoon.

- **blink.cmp v2 needs more than the `blink.lib` repo**: `library_available()`
  stayed false until the native matcher was built (`:BlinkCmp build`, which
  needs cargo — present here). The compiled `libblink_cmp_fuzzy.so` lands in
  `blink.cmp/lib/`, so the 114 MB `target/` directory was removed afterwards.
  `fuzzy.implementation` is `prefer_rust` so a wiped lib degrades silently
  instead of stopping startup with a warning.
- Missing language servers are recorded in `M.missing` and reported by
  `:LspStatus`, never by `vim.notify` at startup — a warning there blocks the
  first screen behind "Press ENTER".
- `gopls` and `typescript-language-server` were installed from pacman and both
  attach after a restart (`go -> gopls`, `typescript`/`tsx -> ts_ls`). Because
  `bin.lua` is PATH-first, the system binaries are picked over mason without a
  config change.
- `<leader>e` originally ran `:Oil .`, which always opened the directory nvim
  started in — opening the explorer after moving into a subdirectory snapped
  back to the project root. It now opens `vim.fs.dirname` of the current
  buffer (falling back to the working directory for unnamed buffers), and
  `<leader>E` is the explicit "working directory" version.

## Tool migration (2026-11-17)

The six tools the config still used from mason were installed from pacman
(`lua-language-server`, `pyright`, `rust-analyzer`, `stylua`, `ruff`,
`tree-sitter-cli`), and mason was cut from 1.1 GB to 71 MB: only `jdtls`
remains, because it has been dropped from the Arch repos. `clangd`, `gopls` and
`typescript-language-server` were already system packages.

Verified after the cut: all seven servers report ready and attach correctly,
format-on-save still works (stylua 2.6.0, ruff 0.17.5 from `/usr/bin`), and a
forced treesitter parser recompile succeeds with `tree-sitter` 0.26.9 from
`/usr/bin`.

Two operational notes:

- The Ryoku repo URL in `/etc/pacman.conf` pointed at
  `.../stable/releases/v1.0.1/$arch`, which 404s; the channel now lives at
  `.../stable/$arch` (same packages, plus two). A failed repo aborts *all*
  database synchronization, which is why the first install attempt did nothing.
- That db carries ryoku 1.0.9 against the installed 1.0.1, so a full `-Syu`
  would upgrade the desktop. Desktop upgrades go through `ryoku update`; the
  tool install was done as a targeted `-Sy` + install of leaf binaries instead.

## Polish pass (2026-11-17)

Eight additions, all chosen by the user. Five are options and keymaps; five repos
were added, taking the tree to 33.

Options (`lua/options.lua`): `ignorecase` + `smartcase` so `/config` matches
`Config` but `/Config` stays exact, `inccommand=split` for a live preview of
`:%s`, `winborder=rounded` so native floats match the pickers, `pumheight=12`,
and an autocmd enabling spell only for markdown/gitcommit/text/tex.

Keymaps: floating terminal (`<leader>t`, plain `jobstart`, no plugin), inlay
hint toggle, per-buffer spell toggle, diagnostic float, undo tree, and the full
gitsigns set (which had signs but no keymaps at all).

Plugins: `mini.animate` (smooth scroll/cursor), `mini.indentscope` (indent
guides), `mini.hipatterns` (TODO/FIXME/HACK/hex), `mbbill/undotree`, and
`grug-far.nvim` for project-wide search *and replace*. grug-far is configured on
first use, like fzf-lua, so it stays out of the startup path.

which-key got group labels, but only for real submenus: `<leader>a` is a
single command, and labelling it as a group would have suggested a menu that
does not exist.

Verified: startup 48.5 ms median (was 49.2 before the five repos, so no
regression), silent first screen, all documented keys resolved by
`nvim_get_keymap` (including the buffer-local gitsigns maps), staging a hunk
really moves it to the index, hipatterns creates its extmarks
(`MiniHipatterns-todo=1`, `-fixme=1`, `-hex_color=1`), the inlay toggle flips
state, and a grug-far run replaced `TODO` with `DONE` in two files and left a
non-matching third file untouched.

One grug-far note: quitting *headless* nvim with `+q!` produces
`Invalid 'id': Expected Lua number` from `inputs.getInputPos`, because its
autocmds read extmarks while the buffer is being torn down. Closing the float
the way a user does is clean, and an explicit `quitall!` after setup is clean,
so this is a headless startup-argument artifact, not a plugin bug.

## Completion pass (2026-11-18)

The completion list was already LSP-driven (`sources = lsp, path, snippets,
buffer`), but two things made it feel weak.

**lua_ls knew nothing about Neovim.** `vim.` returned exactly zero completions:
without `Lua.workspace.library`, lua_ls has no `vim` table at all. Adding
`$VIMRUNTIME` as a library fixes it — Neovim ships `lua/vim/_meta/*.lua` with
every API function, signature and doc. Verified: `vim.api.nvim_buf_g` now
returns 18 real functions including `nvim_buf_get_lines`, `vim.keymap.s` returns
`set`.

Two deliberate limits, both measured:

- Plugin roots are *not* library entries. They add `require()` completion into
  plugin source, but they push the first completion in a fresh Lua buffer from
  ~2.2 s to ~7.9 s while lua_ls indexes every plugin. The Neovim API is the part
  that matters, so only `$VIMRUNTIME` goes in.
- `maxPreload`/`preloadFileSize` are not needed. lua_ls 3.19 already defaults to
  5000 files / 500 KB, comfortably above `api.gen.lua` at 112 KB. (An earlier
  guess that api.gen.lua was being skipped by the 100 KB size limit was wrong;
  the real explanation was that lua_ls returns a partial list for a bare `vim.`
  and exact names only appear once a prefix is typed.)

**Snippets were empty.** blink's snippets source only had LSP snippets, because
nothing supplied a snippet collection. `friendly-snippets` is plain JSON on the
rtp (3.1 MB, zero startup cost, read lazily): Python 58 snippets, Lua 24, Rust
76, in addition to what each server offers.

Rest of the pass: rounded borders on the menu, documentation float and signature
window (matching `winborder`), a `source_name` column in the menu so LSP vs
buffer vs path is visible, and `buffer` completions only from 3 characters,
since buffer words otherwise flood every list.

Startup unchanged at 48.9 ms median, still silent.

### Per-language check, and the one real gap

Same probe against every server (request completion at the end of a line, poll
until something comes back):

| Language | Server | Time to first completion | Items |
| --- | --- | --- | --- |
| C | clangd | 0.0 s | 12 (struct members, keywords) |
| Python | pyright | 0.4 s | 423 (`os.listdir`, `getcwd`, `path`, `environ`, …) |
| Go | gopls | 0.4 s | 61 (`strings.Contains`, `Builder`, `Fields`, …) |
| TypeScript | ts_ls | 0.6 s | 52 String methods |
| Rust (crate) | rust_analyzer | 2.4 s | 299 `Vec` methods |
| Lua | lua_ls | ~2.8 s | 18 `nvim_buf_get*` functions |
| Java | jdtls | 4.1 s | 34 (`System.out`, `err`, `currentTimeMillis`, …) |

The one failure was a loose `.rs` script with no Cargo project: 0 items after
60 s. rust-analyzer deliberately ignores files that belong to no crate unless
they are listed in `rust-analyzer.detachedFiles` — the same thing the VS Code
extension does for a standalone file. `before_init` now fills that list with the
`*.rs` files under the root (skipping `target/`) whenever the root has no
`Cargo.toml`/`rust-project.json`, and the Rust root markers no longer include
`.git` so a loose script roots at its own directory instead of the repository.
Result: 299 items in 2.4 s for the loose file, unchanged for real crates.

Startup after all of this: 38.7 ms median (was 48.9 before the warm run; same
config, same silence — the difference is filesystem cache, not a code change).

## Health pass (2026-11-18)

`:checkhealth` on the finished config, and what it caught:

- `opts.jump.float is deprecated` (removed in 0.14): the diagnostic config used
  the old 0.11 spelling. Now `jump.on_jump` opens the float, so `]d`/`[d` behave
  the same without a deprecation warning. `vim.deprecated` is clean.
- `Unknown filetype 'gotmpl'`: gopls was told about a filetype this Neovim does
  not have (Go templates). Dropped; `filetypes = go, gomod, gowork`.

What the config was still missing, and is now there:

- `]d` / `[d` to walk diagnostics. `<leader>cd` could show a line's diagnostics
  but there was no way to move between them.
- `vim.ui.select` through fzf-lua, so a code action with several candidates
  opens the same rounded fuzzy list as the search commands. Registered on the
  first prompt, not at startup: the fzf-lua require is the most expensive one in
  the tree (~14 ms) and must stay off the startup path. Verified by stubbing the
  register function and checking the wrapper delegates to the replacement.

The remaining `:checkhealth` warnings are all optional external tools that this
setup does not use: image previews in fzf-lua (`viu`/`chafa`/`ueberzugpp`),
ast-grep for grug-far, and the Python/Perl/Ruby/node providers. Nothing to fix.

Startup: 45.2 ms median, silent. All 7 servers `ready`.

One bug the broad smoke test caught (54 theme names, 19 plugin modules, oil and
undotree opened for real):

- The colorscheme picker wrote `.last_theme` *before* applying the scheme. Any
  scheme that fails to load therefore stuck: the next startup read the broken
  name, fell back to tokyonight, and gave no hint why. `theme.set()` now applies
  first and saves only on success. `pywal16` is the case that fails — it reads a
  palette generated by pywal (`~/.cache/wal/colors-wal.vim`) which does not exist
  on this machine — so the picker now warns with that reason instead of printing
  an E5108 traceback. Verified: `set("pywal16")` returns false and leaves the
  saved theme alone; `set("habamax")` applies and saves; restoring the original
  name works.
