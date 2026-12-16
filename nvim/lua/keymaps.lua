-- Every keymap that survived the rebuild, plus the replacements for what left.
local map = vim.keymap.set

-- insert mode
map("i", "jk", "<Esc>", { desc = "Exit Insert Mode" })

-- windows
for _, dir in ipairs({ "h", "j", "k", "l" }) do
  map("n", "<C-" .. dir .. ">", "<C-w>" .. dir, { desc = "Window " .. dir })
end
map("n", "<C-Up>", "<cmd>resize +2<cr>", { desc = "Grow height" })
map("n", "<C-Down>", "<cmd>resize -2<cr>", { desc = "Shrink height" })
map("n", "<C-Left>", "<cmd>vertical resize -2<cr>", { desc = "Shrink width" })
map("n", "<C-Right>", "<cmd>vertical resize +2<cr>", { desc = "Grow width" })
map("n", "<Esc>", "<cmd>nohlsearch<cr>", { desc = "Clear search highlight" })

-- transparency
map("n", "<leader>uT", function()
  require("transparency").toggle()
end, { desc = "Toggle Transparency" })
map("n", "<leader>uc", "<cmd>ColorizerToggle<cr>", { desc = "Toggle Colour Swatches" })

-- Line and visual-selection movement lives in mini.move (plugins/edit.lua).

-- Shared floating terminal: <leader>t is a shell, <leader>r runs a program.
local function floating_terminal(cmd, opts)
  opts = opts or {}
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  local width = math.max(20, math.floor(vim.o.columns * 0.85))
  local height = math.max(6, math.floor(vim.o.lines * 0.8))
  local title = opts.title and (" " .. opts.title .. " ") or nil
  vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = width,
    height = height,
    row = math.floor((vim.o.lines - height) / 2),
    col = math.floor((vim.o.columns - width) / 2),
    style = "minimal",
    border = "rounded",
    title = title,
    title_pos = title and "center" or nil,
  })
  local job_opts = { term = true }
  if opts.cwd then
    job_opts.cwd = opts.cwd
  end
  vim.fn.jobstart(cmd, job_opts)
  vim.cmd.startinsert()
end

-- lazygit in a scratch terminal, no plugin
map("n", "<leader>gg", function()
  local buf = vim.api.nvim_create_buf(false, true)
  vim.cmd("tabnew")
  vim.api.nvim_win_set_buf(0, buf)
  vim.fn.jobstart({ "lazygit" }, { term = true })
  vim.cmd("startinsert")
end, { desc = "Lazygit" })

map("n", "<leader>t", function()
  floating_terminal({ vim.o.shell }, { title = "Terminal" })
end, { desc = "Terminal (floating)" })

-- VSCode-style run button. The command comes from the filetype; the buffer is
-- written first so unsaved edits are what actually runs.
local function first_executable(...)
  for _, exe in ipairs({ ... }) do
    if vim.fn.executable(exe) == 1 then
      return exe
    end
  end
end

local function project_root(dir, marker)
  local current = dir
  while true do
    if vim.fn.filereadable(current .. "/" .. marker) == 1 then
      return current
    end
    local parent = vim.fn.fnamemodify(current, ":h")
    if parent == current then
      return nil
    end
    current = parent
  end
end

local function run_spec(file)
  local ft = vim.bo.filetype
  local dir = vim.fn.fnamemodify(file, ":h")
  local base = vim.fn.fnamemodify(file, ":t")
  local q = vim.fn.shellescape

  if ft == "python" then
    local py = first_executable("python3", "python")
    if py then
      return { py, file }, { cwd = dir, title = py .. " " .. base }
    end
  elseif ft == "lua" then
    local lua = first_executable("lua", "luajit")
    if lua then
      return { lua, file }, { cwd = dir, title = lua .. " " .. base }
    end
  elseif ft == "javascript" or ft == "javascriptreact" then
    local node = first_executable("node")
    if node then
      return { node, file }, { cwd = dir, title = node .. " " .. base }
    end
  elseif ft == "typescript" or ft == "typescriptreact" then
    local ts = first_executable("bun", "tsx")
    if ts then
      return { ts, file }, { cwd = dir, title = ts .. " " .. base }
    end
  elseif ft == "go" then
    local go = first_executable("go")
    if go then
      local mod = project_root(dir, "go.mod")
      if mod then
        return { go, "run", "." }, { cwd = mod, title = "go run . (" .. base .. ")" }
      end
      return { go, "run", file }, { cwd = dir, title = "go run " .. base }
    end
  elseif ft == "rust" then
    local cargo = first_executable("cargo")
    if cargo then
      local root = project_root(dir, "Cargo.toml") or dir
      return { cargo, "run" }, { cwd = root, title = "cargo run (" .. base .. ")" }
    end
  elseif ft == "c" or ft == "cpp" then
    local compiler = ft == "c" and first_executable("gcc", "cc") or first_executable("g++", "clang++")
    if compiler then
      local out = vim.fn.tempname()
      local command = string.format("%s %s -o %s && %s", compiler, q(file), q(out), q(out))
      return { "sh", "-c", command }, { cwd = dir, title = compiler .. " " .. base .. " && run" }
    end
  elseif ft == "sh" or ft == "bash" then
    local sh = first_executable("bash", "sh")
    if sh then
      return { sh, file }, { cwd = dir, title = sh .. " " .. base }
    end
  elseif ft == "ruby" then
    local ruby = first_executable("ruby")
    if ruby then
      return { ruby, file }, { cwd = dir, title = ruby .. " " .. base }
    end
  elseif ft == "php" then
    local php = first_executable("php")
    if php then
      return { php, file }, { cwd = dir, title = php .. " " .. base }
    end
  end

  if vim.fn.executable(file) == 1 then
    return { file }, { cwd = dir, title = base }
  end
  vim.notify("run: no runner for " .. (ft == "" and "this filetype" or ft), vim.log.levels.WARN)
end

map("n", "<leader>r", function()
  local file = vim.api.nvim_buf_get_name(0)
  if file == "" then
    vim.notify("run: open a file first", vim.log.levels.WARN)
    return
  end
  file = vim.fn.fnamemodify(file, ":p")
  if vim.fn.filereadable(file) ~= 1 then
    vim.notify("run: file is not readable: " .. file, vim.log.levels.WARN)
    return
  end
  if vim.bo.modified then
    if vim.bo.readonly or not vim.bo.modifiable then
      vim.notify("run: save this buffer manually first", vim.log.levels.WARN)
      return
    end
    vim.cmd("silent write")
  end
  local cmd, opts = run_spec(file)
  if cmd then
    floating_terminal(cmd, opts)
  end
end, { desc = "Run Current File" })

-- toggles that would otherwise need a plugin
map("n", "<leader>uh", function()
  vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({}))
end, { desc = "Toggle Inlay Hints" })
map("n", "<leader>us", function()
  vim.opt_local.spell = not vim.opt_local.spell:get()
end, { desc = "Toggle Spell Check" })
map("n", "<leader>cd", function()
  vim.diagnostic.open_float({ border = "rounded", source = true })
end, { desc = "Line Diagnostics" })
-- walking diagnostics: the float follows from `jump.on_jump` in lsp.lua
map("n", "]d", function()
  vim.diagnostic.jump({ count = 1 })
end, { desc = "Next Diagnostic" })
map("n", "[d", function()
  vim.diagnostic.jump({ count = -1 })
end, { desc = "Previous Diagnostic" })

-- undo history, branch and all
map("n", "<leader>uU", "<cmd>UndotreeToggle<cr>", { desc = "Undo Tree" })

-- buffers (what barbar used to do)
map("n", "<S-l>", "<cmd>bnext<cr>", { desc = "Next buffer" })
map("n", "<S-h>", "<cmd>bprevious<cr>", { desc = "Previous buffer" })
