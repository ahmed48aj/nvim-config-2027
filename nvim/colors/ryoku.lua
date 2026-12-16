-- ryoku: the editor's colours are the desktop's colours.
--
-- Sourced by `:colorscheme ryoku`. The Ryoku shell daemon writes the live
-- Material You palette to ~/.cache/ryoku/colors.json on every wallpaper/theme
-- change; this reads it at apply time, so the same colours are used by kitty,
-- the shell, the bar and Neovim. Nothing is generated or written back.
local path = vim.fn.expand("~/.cache/ryoku/colors.json")
local f = io.open(path, "r")
if not f then
  error("ryoku: no palette at " .. path, 0)
end
local raw = f:read("*a")
f:close()
local ok, p = pcall(vim.json.decode, raw)
if not ok or type(p) ~= "table" or not p.background or not p.foreground then
  error("ryoku: invalid palette at " .. path, 0)
end

local function hex(key, fallback)
  local value = p[key]
  if type(value) == "string" and value:match("^#%x%x%x%x%x%x$") then
    return value
  end
  return fallback
end

local bg = hex("background", "#18120b")
local fg = hex("foreground", "#ede0d4")

-- Light wallpapers produce light palettes. Set background BEFORE clearing and
-- painting: changing 'background' resets Neovim's default Normal highlight, so
-- doing it last would overwrite the palette colours just applied.
local r = tonumber(bg:sub(2, 3), 16) or 0
local g = tonumber(bg:sub(4, 5), 16) or 0
local b = tonumber(bg:sub(6, 7), 16) or 0
vim.o.background = (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255 > 0.5 and "light" or "dark"

vim.cmd("highlight clear")
if vim.g.syntax_on == 1 then
  vim.cmd("syntax reset")
end

local muted = hex("color8", fg)
local border = hex("outline", muted)
local surface = hex("surfaceContainerLow", bg)
local surface2 = hex("surfaceContainer", muted)
local red = hex("color1", "#ffb4ab")
local green = hex("color2", "#f5bc6f")
local yellow = hex("color3", "#b9cda0")
local blue = hex("color4", "#dec2a1")
local magenta = hex("color5", "#f5bc6f")
local cyan = hex("color6", "#b9cda0")
local bright = hex("color15", fg)
local warn = hex("color11", yellow)
local err = hex("error", red)

local function set(group, spec)
  vim.api.nvim_set_hl(0, group, spec)
end
local function link(group, target)
  vim.api.nvim_set_hl(0, group, { link = target })
end

-- core editor
set("Normal", { fg = fg, bg = bg })
set("NormalNC", { fg = fg, bg = bg })
set("NormalFloat", { fg = fg, bg = surface })
set("FloatBorder", { fg = border, bg = surface })
set("FloatTitle", { fg = blue, bg = surface, bold = true })
set("Comment", { fg = muted, italic = true })
set("Constant", { fg = bright })
set("String", { fg = green })
set("Character", { fg = green })
set("Number", { fg = yellow })
set("Float", { fg = yellow })
set("Boolean", { fg = yellow })
set("Identifier", { fg = fg })
set("Function", { fg = blue })
set("Keyword", { fg = red })
set("Statement", { fg = red })
set("Conditional", { fg = magenta })
set("Repeat", { fg = magenta })
set("Label", { fg = cyan })
set("Exception", { fg = red, bold = true })
set("Operator", { fg = magenta })
set("PreProc", { fg = magenta })
set("Include", { fg = magenta })
set("Define", { fg = magenta })
set("Macro", { fg = magenta })
set("Type", { fg = cyan })
set("StorageClass", { fg = cyan })
set("Structure", { fg = cyan })
set("Typedef", { fg = cyan })
set("Special", { fg = yellow })
set("SpecialChar", { fg = yellow })
set("Tag", { fg = blue })
set("Delimiter", { fg = muted })
set("Error", { fg = err, bold = true })
set("Todo", { fg = magenta, bold = true })
set("Underlined", { underline = true })
set("Bold", { bold = true })
set("Italic", { italic = true })
set("Ignore", { fg = muted })
set("Conceal", { fg = muted, bg = bg })

-- cursor, selection and search
set("Cursor", { fg = bg, bg = fg })
set("lCursor", { fg = bg, bg = fg })
set("Visual", { bg = surface2 })
set("VisualNOS", { bg = surface2 })
set("Search", { fg = bg, bg = yellow })
set("IncSearch", { fg = bg, bg = magenta })
set("MatchParen", { fg = bg, bg = cyan, bold = true })
set("QuickFixLine", { bg = surface2 })

-- chrome
set("LineNr", { fg = muted, bg = bg })
set("CursorLineNr", { fg = bright, bg = bg, bold = true })
set("CursorLine", { bg = surface })
set("CursorColumn", { bg = surface })
set("ColorColumn", { bg = surface })
set("SignColumn", { bg = bg })
set("FoldColumn", { fg = muted, bg = bg })
set("Folded", { fg = muted, bg = surface })
set("StatusLine", { fg = fg, bg = surface })
set("StatusLineNC", { fg = muted, bg = surface })
set("WinBar", { fg = muted, bg = bg })
set("WinBarNC", { fg = muted, bg = bg })
set("TabLine", { fg = muted, bg = surface })
set("TabLineFill", { bg = bg })
set("TabLineSel", { fg = fg, bg = surface2, bold = true })
set("WinSeparator", { fg = border, bg = bg })
set("VertSplit", { fg = border, bg = bg })
set("EndOfBuffer", { fg = bg })
set("NonText", { fg = muted })
set("Whitespace", { fg = muted })
set("SpecialKey", { fg = muted })
set("Directory", { fg = blue })
set("Title", { fg = blue, bold = true })
set("ModeMsg", { fg = fg })
set("MoreMsg", { fg = green })
set("Question", { fg = cyan })
set("WarningMsg", { fg = warn })
set("ErrorMsg", { fg = err, bold = true })

-- completion, menus and popups
set("Pmenu", { fg = fg, bg = surface })
set("PmenuSel", { fg = bg, bg = blue })
set("PmenuKind", { fg = cyan, bg = surface })
set("PmenuKindSel", { fg = bg, bg = cyan })
set("PmenuExtra", { fg = muted, bg = surface })
set("PmenuExtraSel", { fg = bg, bg = blue })
set("PmenuSbar", { bg = surface2 })
set("PmenuThumb", { bg = muted })
link("BlinkCmpMenu", "Pmenu")
link("BlinkCmpMenuBorder", "FloatBorder")
link("BlinkCmpMenuSelection", "PmenuSel")
link("BlinkCmpLabel", "Pmenu")
link("BlinkCmpLabelDeprecated", "Comment")
link("BlinkCmpLabelMatch", "PmenuSel")
link("BlinkCmpSource", "Comment")
link("BlinkCmpDoc", "NormalFloat")
link("BlinkCmpDocBorder", "FloatBorder")
link("BlinkCmpDocSeparator", "FloatBorder")
link("BlinkCmpSignatureHelp", "NormalFloat")
link("BlinkCmpSignatureHelpBorder", "FloatBorder")
link("BlinkCmpSignatureHelpActiveParameter", "Search")
link("BlinkCmpGhostText", "Comment")
link("FzfLuaNormal", "NormalFloat")
link("FzfLuaBorder", "FloatBorder")
link("FzfLuaTitle", "FloatTitle")
link("FzfLuaPreviewNormal", "NormalFloat")
link("FzfLuaPreviewBorder", "FloatBorder")
link("FzfLuaCursorLine", "Visual")
link("OilNormal", "NormalFloat")
link("OilFloatNormal", "NormalFloat")
link("OilFloatBorder", "FloatBorder")
link("OilListBorder", "FloatBorder")
link("OilPreviewNormal", "NormalFloat")
link("WhichKeyFloat", "NormalFloat")
link("WhichKeyBorder", "FloatBorder")
link("WhichKeyGroup", "Keyword")
link("WhichKeyDesc", "Identifier")
link("WhichKeySeparator", "Comment")

-- spelling and diffs
set("SpellBad", { fg = err, undercurl = true })
set("SpellCap", { fg = warn, undercurl = true })
set("SpellRare", { fg = magenta, undercurl = true })
set("SpellLocal", { fg = cyan, undercurl = true })
set("DiffAdd", { fg = green, bg = surface })
set("DiffChange", { fg = blue, bg = surface })
set("DiffDelete", { fg = red, bg = surface })
set("DiffText", { fg = bg, bg = blue })

-- diagnostics and LSP
set("DiagnosticError", { fg = err })
set("DiagnosticWarn", { fg = warn })
set("DiagnosticInfo", { fg = blue })
set("DiagnosticHint", { fg = cyan })
set("DiagnosticOk", { fg = green })
set("DiagnosticVirtualTextError", { fg = err, bg = surface })
set("DiagnosticVirtualTextWarn", { fg = warn, bg = surface })
set("DiagnosticVirtualTextInfo", { fg = blue, bg = surface })
set("DiagnosticVirtualTextHint", { fg = cyan, bg = surface })
set("DiagnosticUnderlineError", { fg = err, undercurl = true })
set("DiagnosticUnderlineWarn", { fg = warn, undercurl = true })
set("DiagnosticUnderlineInfo", { fg = blue, undercurl = true })
set("DiagnosticUnderlineHint", { fg = cyan, undercurl = true })
set("DiagnosticSignError", { fg = err, bg = bg })
set("DiagnosticSignWarn", { fg = warn, bg = bg })
set("DiagnosticSignInfo", { fg = blue, bg = bg })
set("DiagnosticSignHint", { fg = cyan, bg = bg })
set("LspReferenceText", { bg = surface2 })
set("LspReferenceRead", { bg = surface2 })
set("LspReferenceWrite", { bg = surface2 })
set("LspInlayHint", { fg = muted, bg = surface })
set("LspSignatureActiveParameter", { fg = yellow, bold = true })
set("GitSignsAdd", { fg = green, bg = bg })
set("GitSignsChange", { fg = warn, bg = bg })
set("GitSignsDelete", { fg = red, bg = bg })

-- treesitter captures (links keep every plugin's semantic groups consistent)
local captures = {
  ["@comment"] = "Comment",
  ["@keyword"] = "Keyword",
  ["@keyword.function"] = "Keyword",
  ["@keyword.operator"] = "Operator",
  ["@function"] = "Function",
  ["@function.call"] = "Function",
  ["@variable"] = "Identifier",
  ["@variable.builtin"] = "Constant",
  ["@variable.parameter"] = "Identifier",
  ["@constant"] = "Constant",
  ["@constant.builtin"] = "Constant",
  ["@string"] = "String",
  ["@number"] = "Number",
  ["@boolean"] = "Boolean",
  ["@type"] = "Type",
  ["@type.definition"] = "Type",
  ["@field"] = "Identifier",
  ["@property"] = "Identifier",
  ["@attribute"] = "Special",
  ["@tag"] = "Tag",
  ["@tag.attribute"] = "Special",
  ["@punctuation.delimiter"] = "Delimiter",
  ["@punctuation.bracket"] = "Delimiter",
  ["@markup.heading"] = "Title",
  ["@markup.link"] = "Directory",
  ["@markup.strong"] = "Bold",
  ["@markup.emphasis"] = "Italic",
  ["@markup.raw"] = "String",
  ["@diff.plus"] = "DiffAdd",
  ["@diff.minus"] = "DiffDelete",
  ["@diff.delta"] = "DiffChange",
}
for capture, target in pairs(captures) do
  link(capture, target)
end

vim.g.colors_name = "ryoku"
