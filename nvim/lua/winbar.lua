-- Top bar: the current file's path, relative to the working directory.
-- Used from 'winbar' in options.lua; evaluated per window, not cached.
local M = {}

function M.render()
  local name = vim.fn.expand("%:p")
  -- No file (dashboard, scratch terminal) or a special buffer (oil, help,
  -- quickfix): an empty string hides the bar without a blank line.
  if name == "" or vim.bo.buftype ~= "" then
    return ""
  end

  -- relative to cwd inside the project, ~/… for files outside it
  local path = vim.fn.fnamemodify(name, ":~:.")
  local dir, file = path:match("^(.*/)([^/]+)$")
  if not dir then
    dir, file = "", path
  end

  local out = ""
  if dir ~= "" then
    out = "%#Directory#" .. vim.fn.escape(dir, "%") .. "%*"
  end
  out = out .. "%#WinBar#" .. vim.fn.escape(file, "%") .. "%*"

  -- LSP context (class › function › …) after the path. navic is attached only
  -- when a server supports document symbols, so most buffers render no extra.
  local ok, navic = pcall(require, "nvim-navic")
  if ok and navic.is_available() then
    local context = navic.get_location()
    if context ~= "" then
      out = out .. "%#NavicSeparator# › %*" .. context
    end
  end
  return out
end

return M
