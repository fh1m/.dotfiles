local M = {}
function M.setup()
  local dap = require('dap')
  local python = vim.fn.stdpath('data') .. '/mason/packages/debugpy/venv/bin/python'
  if vim.fn.executable(python) == 1 then
    require('dap-python').setup(python)
    require('dap-python').resolve_python = require('sensei.environment').python
  end
  local codelldb = vim.fn.exepath('codelldb')
  if codelldb == '' then
    local mason = vim.fn.stdpath('data') .. '/mason/bin/codelldb'
    if vim.fn.executable(mason) == 1 then codelldb = mason end
  end
  if codelldb ~= '' then
    dap.adapters.codelldb = { type = 'executable', command = codelldb }
    local launch = { name = 'Launch compiled program', type = 'codelldb', request = 'launch',
      program = function() return vim.fn.input('Executable: ', require('sensei.environment').profile().root .. '/', 'file') end,
      cwd = function() return require('sensei.environment').profile().root end, stopOnEntry = false }
    dap.configurations.cpp = { launch }; dap.configurations.c = { launch }; dap.configurations.rust = { launch }
  end
  local delve = vim.fn.exepath('dlv')
  if delve ~= '' then
    dap.adapters.go = {
      type = 'server', port = '${port}',
      -- Delve acknowledges launch after building the package, including on a cold cache.
      options = { initialize_timeout_sec = 15 },
      executable = { command = delve, args = { 'dap', '-l', '127.0.0.1:${port}' } },
    }
    local function module()
      return vim.fs.root(0, 'go.mod') or require('sensei.environment').profile().root
    end
    dap.configurations.go = {
      { name = 'Debug current Go package', type = 'go', request = 'launch', mode = 'debug', program = '${fileDirname}', cwd = module },
      { name = 'Debug current Go package tests', type = 'go', request = 'launch', mode = 'test', program = '${fileDirname}', cwd = module },
    }
  end
  local node = vim.fn.exepath('node')
  local js_debug = vim.fn.exepath('js-debug-adapter')
  local standalone = vim.fn.expand('~/.local/opt/js-debug-v1.140.0/js-debug/src/dapDebugServer.js')
  if js_debug ~= '' or (node ~= '' and vim.uv.fs_stat(standalone)) then
    local command = js_debug
    local args = { '${port}', '127.0.0.1' }
    if command == '' then
      command = node
      table.insert(args, 1, standalone)
    end
    local adapter = { type = 'server', host = '127.0.0.1', port = '${port}',
      executable = { command = command, args = args } }
    dap.adapters['pwa-node'] = adapter
    dap.adapters.node = adapter
    local attach = { name = 'Attach to Node on localhost:9229', type = 'pwa-node',
      request = 'attach', address = '127.0.0.1', port = 9229, cwd = '${workspaceFolder}' }
    local launch = { name = 'Debug current JavaScript file', type = 'pwa-node',
      request = 'launch', program = '${file}', cwd = '${workspaceFolder}' }
    dap.configurations.javascript = { launch, attach }
    dap.configurations.typescript = { attach }
  end
  require('dapui').setup({ controls = { enabled = false },
    layouts = { { elements = { { id = 'scopes', size = 0.6 }, { id = 'breakpoints', size = 0.2 }, { id = 'stacks', size = 0.2 } }, size = 42, position = 'left' },
      { elements = { { id = 'repl', size = 0.5 }, { id = 'console', size = 0.5 } }, size = 10, position = 'bottom' } }, floating = { border = 'single' } })
  dap.listeners.after.event_initialized.sensei = function() require('dapui').open() end
  dap.listeners.before.event_terminated.sensei = function() require('dapui').close() end
  dap.listeners.before.event_exited.sensei = function() require('dapui').close() end
end
return M
