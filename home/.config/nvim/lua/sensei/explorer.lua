local M = {}
function M.setup()
  local api = require('nvim-tree.api')
  local Badge = api.Decorator:extend()
  local state = (vim.env.SENSEI_HOST_HOME or vim.fn.expand('~')) .. '/.local/state/sensei-editor/activity'
  function Badge:new()
    self.enabled = true
    self.icon_placement = 'after'
  end
  function Badge:icons(node)
    if node.type ~= 'file' then return end
    local path = vim.uv.fs_realpath(node.absolute_path) or node.absolute_path
    local receipt = state .. '/' .. vim.fn.sha256(path)
    local stat = vim.uv.fs_stat(receipt)
    if not stat or os.time() - stat.mtime.sec > 120 then return end
    local file = io.open(receipt)
    if not file then return end
    local agent = file:read(8)
    file:close()
    if agent == 'claude' then return { { str = '✦ Claude', hl = { 'DiagnosticWarn' } } } end
    if agent == 'codex' then return { { str = '◆ Codex', hl = { 'DiagnosticInfo' } } } end
  end
  require('nvim-tree').setup({
    disable_netrw = true,
    hijack_netrw = true,
    view = { width = 38 },
    filesystem_watchers = { ignore_dirs = { '/build', '/install', '/log', '/node_modules', '/.venv' } },
    renderer = { decorators = { Badge, 'Git', 'Modified', 'Diagnostics' } },
    diagnostics = { enable = true },
  })
  vim.keymap.set('n', '<leader>we', api.tree.toggle, { desc = 'Project explorer' })
  vim.api.nvim_create_autocmd('VimEnter', { callback = function()
    if #vim.api.nvim_list_uis() == 0 then return end
    local filename = vim.fn.argv(0)
    local directory = filename ~= '' and vim.fn.isdirectory(filename) == 1
    local starting_path = filename ~= '' and vim.fn.fnamemodify(filename, ':p') or vim.fn.getcwd()
    local root = vim.fs.root(starting_path, { '.git', 'colcon.meta', 'platformio.ini' })
      or (directory and starting_path or vim.fn.fnamemodify(starting_path, ':h'))
    vim.t.sensei_project_root = root
    local editor_window = vim.api.nvim_get_current_win()
    api.tree.open({ path = root, focus = directory or filename == '', find_file = not directory })
    if filename ~= '' and not directory and vim.api.nvim_win_is_valid(editor_window) then
      vim.api.nvim_set_current_win(editor_window)
    end
  end })
  local last_change, expires
  local timer = vim.uv.new_timer()
  timer:start(1000, 1000, vim.schedule_wrap(function()
    if not api.tree.is_visible() then return end
    local stat = vim.uv.fs_stat(state)
    if not stat then return end
    local stamp = stat.mtime.sec .. ':' .. stat.mtime.nsec
    if stamp ~= last_change or (expires and os.time() >= expires) then
      expires = stamp ~= last_change and (os.time() + 121) or nil
      last_change = stamp
      api.tree.reload()
    end
  end))
  vim.api.nvim_create_autocmd('VimLeavePre', { callback = function() timer:close() end })
end
return M
