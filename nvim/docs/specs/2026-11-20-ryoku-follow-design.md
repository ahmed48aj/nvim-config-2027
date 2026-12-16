# Neovim follows the Ryoku desktop theme — design (2026-11-20)

## Intent

The user wants **one** colorscheme entry, `ryoku`, whose colours are the desktop's
colours and stay in sync with them. The other twelve colorschemes stay as manual
choices: choosing one gives that theme exactly as before (it stops following),
and choosing `ryoku` again resumes following the desktop immediately.

Why: the machine's real theme source is the desktop (wallpaper plus Material You
scheme). The old LazyVim config only pushed the palette into tokyonight, and the
saved `solarized-osaka-vivid` meant that in practice Neovim never followed it.
This removes the tokyonight-only condition instead of asking the user to pick a
specific family.

## Goals

- Neovim's `ryoku` theme uses the exact colours in `~/.cache/ryoku/colors.json`
  (base16 `color0`–`color15` plus the semantic tokens), not an approximation.
- It re-applies automatically when the desktop palette changes, including while
  Neovim is already open and focused.
- It is a normal colorscheme entry: `:colorscheme ryoku`, `<Space>ft` picker,
  `.last_theme` persistence, transparency toggle and all LSP/plugin highlights
  keep working.
- Manual themes remain untouched; switching back to `ryoku` restores sync.

## Non-goals / anti-goals

- No editing of Ryoku-owned config (`~/.config/ryoku/theme.json`, matugen's
  `apps.toml`), no new plugins, no network access, no hand-written palette file.
- Not converting the other twelve themes into palette-following themes.
- No attempt to guess a named desktop theme: the desktop publishes a palette,
  not a colorscheme name, so the palette is the source of truth.

## Constraints

- `~/.cache/ryoku/colors.json` is written by the Ryoku shell daemon (matugen) on
  wallpaper/theme changes. Neovim reads it, never writes it.
- The palette changes at runtime; highlight groups must be re-applied, which
  also re-fires `ColorScheme` autocmds (transparency re-applies on top).
- Startup budget stays as it is (~40 ms); the palette is read only when `ryoku`
  is active, and nothing is required at startup that was not already there.

## Approaches considered

1. **Palette-first colorscheme in Neovim (chosen).** Add `colors/ryoku.lua`,
   which reads the JSON at apply time and sets a curated set of highlight groups
   from the palette. A watcher in `lua/theme.lua` re-applies it when the palette
   mtime changes, but only while `ryoku` is the active theme. One new file, no
   changes outside `~/.config/nvim`, exact colours, works with any desktop
   scheme (including light ones).
2. **Map desktop → one of the twelve existing themes.** Detect dark/light from
   the background and pick `tokyonight-day` or `tokyonight-storm`, tinted as the
   old bridge did. Smaller, but the desktop exposes no named theme to map from
   (`scheme: mono`, `followWallpaper: true`), so the mapping would be arbitrary
   and the colours would only approximately match.
3. **Matugen template generating the Neovim theme.** The desktop would write a
   Lua colorscheme file on every repaint, as it already does for kitty and Zed.
   Equally exact, but needs a new template plus an entry in the forked
   `apps.toml`, adding moving parts outside Neovim for a single app.

1 is chosen: it is exact, self-contained, and keeps the existing picker intact.

## How it will work

- `colors/ryoku.lua`: parse `~/.cache/ryoku/colors.json` once per apply. Map the
  base16 slots to core editor groups (Normal, Comment, Cursor, Visual, LineNr,
  Pmenu, floats), syntax/Treesitter groups, diagnostics, and plugin groups that
  do not link to core ones. Use the semantic `background`/`foreground` for the
  main pair. If the file is missing or invalid, declare no colours and let the
  existing fallback logic handle it. `vim.g.colors_name` will be `ryoku`.
- `lua/theme.lua`: when `ryoku` is applied, start a lightweight watcher for the
  palette file — a FocusGained check (existing mechanism) plus a ~2 s timer so
  it also changes while Neovim stays focused. Both are mtime-gated, so a normal
  repaint or focus change does nothing. The watcher is stopped whenever another
  colorscheme is applied, and started again on returning to `ryoku`.
- `theme.set("ryoku")` saves the name like any other choice; the picker picks it
  up automatically because it enumerates `:colorscheme` completions. Save
  `ryoku` as the initial `.last_theme` so a fresh config follows the desktop by
  default.
- Transparency, which re-applies on `ColorScheme`, keeps working unchanged.
- Docs: README (new theme, how manual override/follow works) and the design spec
  (this document, with the implementation outcome appended).

## Implementation outcome

Implemented as designed. `colors/ryoku.lua` reads the palette at apply time and
paints core, syntax, Treesitter, diagnostic, LSP and plugin groups; `lua/theme.lua`
owns the mtime-gated watcher. One detail found during testing: `vim.o.background`
must be set **before** `highlight clear` and the highlight setup, because changing
it resets Neovim's default `Normal` highlight — setting it last clobbered the
palette background on a light wallpaper. Fixed in the colorscheme itself.

Verification (headless, 2026-11-20):

- `stylua --check lua/theme.lua colors/ryoku.lua` clean.
- Startup 37.5–39.0 ms over five runs; no output on a plain start.
- `ryoku` appears in the picker (55 entries); `.last_theme` defaults to `ryoku`.
- `Normal` fg/bg are exactly `foreground`/`background` from the palette.
- Selecting `gruvbox` stops sync (palette changes and FocusGained are ignored);
  selecting `ryoku` again repaints from the current palette immediately.
- Palette repaint works both on FocusGained and from the 2 s timer with no focus
  change; a no-change focus/tick does nothing.
- Transparency on/off still works on top of `ryoku`.
- With the palette file missing, startup falls back to `tokyonight-night` and
  leaves the saved theme untouched.
- All seven language servers still report `ready`.
