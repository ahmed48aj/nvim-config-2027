-- Language servers through 0.12's native API. A server that is not installed is
-- simply not enabled — nothing is downloaded.
--
-- This Neovim ships no bundled configs in runtime/lsp/, so `filetypes` and
-- `root_dir` are not inherited: a config without them attaches to *every*
-- buffer. Both are spelled out per server below.
local bin = require("bin")
local M = {}

M.bin = bin

local capabilities = vim.lsp.protocol.make_client_capabilities()
local ok, blink = pcall(require, "blink.cmp")
if ok then
  capabilities = blink.get_lsp_capabilities(capabilities)
end
vim.lsp.config("*", { capabilities = capabilities })

vim.diagnostic.config({
  -- Full message on the line the cursor is on, short markers everywhere else.
  -- Both handlers exclude each other's line, so they never stack up.
  virtual_lines = { current_line = true },
  virtual_text = { current_line = false, spacing = 4, prefix = "●", source = "if_many" },
  severity_sort = true,
  float = { border = "rounded", source = true },
  -- `jump.float` was deprecated in 0.12 (gone in 0.14). The replacement runs on
  -- every ]d/[d, so the message still floats up while the cursor moves.
  jump = {
    on_jump = function(_, bufnr)
      vim.diagnostic.open_float({ bufnr = bufnr, scope = "cursor", focus = false })
    end,
  },
})

-- Project markers, with a single-file fallback so a script opened from
-- anywhere still gets a server.
local function root(markers)
  return function(bufnr, on_dir)
    local found = vim.fs.root(bufnr, markers)
    on_dir(found or vim.fs.dirname(vim.api.nvim_buf_get_name(bufnr)))
  end
end

-- A server that is not installed is not an error worth interrupting startup
-- for: it is recorded, and `:LspStatus` reports it on request.
M.missing = {}
local configured = {}

local function enable(name, spec)
  local cmd = bin(spec.bin)
  if not cmd then
    M.missing[name] = spec.bin
    return
  end
  configured[#configured + 1] = name

  local config = spec.config or {}
  config.cmd = vim.list_extend({ cmd }, spec.args or {})
  if spec.filetypes then
    config.filetypes = spec.filetypes
  end
  if spec.root then
    config.root_dir = root(spec.root)
  end

  vim.lsp.config(name, config)
  vim.lsp.enable(name)
end

enable("lua_ls", {
  bin = "lua-language-server",
  filetypes = { "lua" },
  root = { ".luarc.json", ".luarc.jsonc", ".stylua.toml", "stylua.toml", ".git" },
  config = {
    settings = {
      Lua = {
        diagnostics = { globals = { "vim" } },
        workspace = {
          checkThirdParty = false,
          -- Without this lua_ls knows nothing about Neovim: `vim.` returned zero
          -- completions and `vim.api.nvim_buf_get_` nothing either. $VIMRUNTIME
          -- ships lua/vim/_meta/*.lua with every function, signature and doc.
          -- Plugin roots are deliberately not added: they only add require()
          -- completion into plugin internals, at the cost of ~6 s more indexing
          -- before the first completion works.
          library = { vim.env.VIMRUNTIME },
        },
        runtime = { version = "LuaJIT" },
        completion = { callSnippet = "Replace" },
        hint = { enable = true },
      },
    },
  },
})

enable("pyright", {
  bin = "pyright-langserver",
  args = { "--stdio" },
  filetypes = { "python" },
  root = { "pyproject.toml", "setup.py", "setup.cfg", "requirements.txt", "Pipfile", "pyrightconfig.json", ".git" },
  config = {
    settings = {
      python = { analysis = { typeCheckingMode = "basic", autoImportCompletions = true } },
    },
  },
})

enable("rust_analyzer", {
  bin = "rust-analyzer",
  filetypes = { "rust" },
  -- No `.git` here on purpose. A loose script (no crate anywhere) then roots at
  -- its own directory, which is what the detached-file mode below needs; with
  -- `.git` it would root at the repository and stay silent.
  root = { "Cargo.toml", "Cargo.lock", "rust-project.json" },
  config = {
    -- rust-analyzer ignores .rs files that belong to no crate: a loose script
    -- used to get 0 completions and no hover. `detachedFiles` is the switch for
    -- exactly this (the VS Code extension sends the open file the same way);
    -- listing the *.rs files of the root gives them sysroot and prelude, so
    -- `v.` completes all 299 Vec methods in ~2.4 s.
    before_init = function(_, config)
      local dir = config.root_dir
      local project = dir
        and (vim.fn.filereadable(dir .. "/Cargo.toml") == 1 or vim.fn.filereadable(dir .. "/rust-project.json") == 1)
      if not dir or project then
        return
      end
      local files = vim.fn.glob(dir .. "/**/*.rs", false, true)
      local kept = {}
      for _, file in ipairs(files) do
        if not file:find("/target/", 1, true) then
          kept[#kept + 1] = file
        end
      end
      config.settings["rust-analyzer"].detachedFiles = kept
    end,
    settings = {
      ["rust-analyzer"] = {
        checkOnSave = true,
        cargo = { allFeatures = true },
        check = { command = "clippy" },
      },
    },
  },
})

enable("gopls", {
  bin = "gopls",
  filetypes = { "go", "gomod", "gowork" },
  root = { "go.work", "go.mod", ".git" },
})

enable("ts_ls", {
  bin = "typescript-language-server",
  args = { "--stdio" },
  filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact" },
  root = { "tsconfig.json", "jsconfig.json", "package.json", ".git" },
})

enable("clangd", {
  bin = "clangd",
  args = { "--background-index", "--clang-tidy", "--header-insertion=iwyu" },
  filetypes = { "c", "cpp", "objc", "objcpp", "cuda", "proto" },
  root = {
    ".clangd",
    ".clang-tidy",
    ".clang-format",
    "compile_commands.json",
    "compile_flags.txt",
    "configure.ac",
    ".git",
  },
  config = { init_options = { clangdFileStatus = true } },
})

-- Java: the mason-installed jdtls launcher, with Lombok if it is there.
local jdtls = bin("jdtls")
if jdtls then
  local lombok = vim.fn.expand("~/.local/share/nvim/mason/packages/jdtls/lombok.jar")
  local args = { "--jvm-arg=-Xms256m" }
  if vim.fn.filereadable(lombok) == 1 then
    table.insert(args, "--jvm-arg=-javaagent:" .. lombok)
  end
  vim.lsp.config("jdtls", {
    cmd = vim.list_extend({ jdtls }, args),
    filetypes = { "java" },
    root_dir = root({
      "gradlew",
      "mvnw",
      "pom.xml",
      "build.gradle",
      "build.gradle.kts",
      "settings.gradle",
      "settings.gradle.kts",
      ".git",
    }),
    init_options = { extendedClientCapabilities = { resolveAdditionalTextEditsSupport = true } },
  })
  vim.lsp.enable("jdtls")
  configured[#configured + 1] = "jdtls"
end

-- What is actually available, on request instead of on every startup.
vim.api.nvim_create_user_command("LspStatus", function()
  local lines = {}
  for _, name in ipairs(configured) do
    lines[#lines + 1] = ("  %-12s ready"):format(name)
  end
  local missing = {}
  for name, binary in pairs(M.missing) do
    lines[#lines + 1] = ("  %-12s missing (%s)"):format(name, binary)
    missing[#missing + 1] = binary
  end
  if #missing > 0 then
    table.sort(missing)
    lines[#lines + 1] = ""
    lines[#lines + 1] = "install: sudo pacman -S --needed " .. table.concat(missing, " ")
  end
  print("language servers\n" .. table.concat(lines, "\n"))
end, { desc = "Show which language servers are ready and which are missing" })

-- Buffer-local keys once a server attaches.
vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("nvim-lite-lsp", { clear = true }),
  callback = function(args)
    -- Breadcrumbs in the winbar: attach navic only to servers that can reply
    -- to textDocument/documentSymbol, and only once per buffer.
    local client = vim.lsp.get_client_by_id(args.data.client_id)
    if client and client.server_capabilities.documentSymbolProvider then
      pcall(require("nvim-navic").attach, client, args.buf)
    end

    local map = function(mode, lhs, rhs, desc)
      vim.keymap.set(mode, lhs, rhs, { buffer = args.buf, desc = desc })
    end
    map("n", "gd", vim.lsp.buf.definition, "Go to definition")
    map("n", "gr", vim.lsp.buf.references, "Go to references")
    map("n", "gI", vim.lsp.buf.implementation, "Go to implementation")
    map("n", "K", vim.lsp.buf.hover, "Hover documentation")
    map("n", "<leader>cr", vim.lsp.buf.rename, "Rename symbol")
    map("n", "<leader>ca", vim.lsp.buf.code_action, "Code action")
    map("n", "<leader>cf", function()
      require("conform").format({ async = true, lsp_format = "fallback" })
    end, "Format buffer")
    map("n", "<leader>ci", vim.lsp.buf.incoming_calls, "Incoming calls")
  end,
})

return M
