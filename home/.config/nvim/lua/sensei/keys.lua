local key = function(lhs, rhs, desc, mode) vim.keymap.set(mode or 'n', lhs, rhs, { desc = desc }) end
key('<Esc>', '<cmd>nohlsearch<cr>', 'Clear search')
key('<leader>wv', '<C-w>v', 'Vertical split')
key('<leader>ws', '<C-w>s', 'Horizontal split')
key('<leader>wq', '<C-w>q', 'Close split')
key('<leader>ww', '<C-w>w', 'Next split')
key('<C-h>', '<C-w>h', 'Left split')
key('<C-j>', '<C-w>j', 'Lower split')
key('<C-k>', '<C-w>k', 'Upper split')
key('<C-l>', '<C-w>l', 'Right split')
key('<leader>cd', vim.diagnostic.open_float, 'Explain diagnostic')
vim.api.nvim_create_user_command('DevTerminal', function()
  local root = require('sensei.environment').profile().root
  vim.cmd('botright 12new')
  local job = vim.fn.jobstart({ vim.o.shell }, { term = true, cwd = root })
  if job <= 0 then
    vim.cmd.close()
    vim.notify('Could not start a shell in ' .. root, vim.log.levels.ERROR)
    return
  end
  vim.cmd.startinsert()
end, { desc = 'Open a terminal in the project root' })

key('<leader>pm', function()
  local project = require('sensei.environment').profile()
  local actions = {
    { 'Explorer', 'NvimTreeFocus' },
    { 'Environment and active language servers', 'DevInfo' },
    { 'Project terminal', 'DevTerminal' },
    { 'Run a project task', 'OverseerRun' },
    { 'Test summary', 'Neotest summary' },
    { 'Debugger panels', 'DapToggleUI' },
    { 'Review changes', 'DiffviewOpen' },
    { 'GitHub issues', 'Octo issue list' },
    { 'GitHub pull requests', 'Octo pr list' },
  }
  vim.ui.select(actions, {
    prompt = vim.fn.fnamemodify(project.root, ':t') .. ' · ' .. require('sensei.environment').label(),
    format_item = function(item) return item[1] end,
  }, function(item)
    if not item then return end
    if item[2] == 'DapToggleUI' then
      require('dap')
      require('dapui').toggle()
    else
      vim.cmd(item[2])
    end
  end)
end, 'Project controls')
key('<leader>pe', '<cmd>DevEnvironment<cr>', 'Select interpreter')
key('<leader>pi', '<cmd>DevInfo<cr>', 'Inspect environment')
local function launcher(args)
  local host = vim.env.SENSEI_HOST_HOME or vim.fn.expand('~')
  local command = { host .. '/.local/bin/sensei-dev' }
  vim.list_extend(command, args)
  vim.system(command, { text = true }, function(r)
    vim.schedule(function() if r.code ~= 0 then vim.notify(r.stderr or r.stdout or 'Launcher failed', vim.log.levels.ERROR) end end)
  end)
end
key('<leader>pp', function()
  local host = vim.env.SENSEI_HOST_HOME or vim.fn.expand('~')
  if vim.env.TMUX then
    vim.system({ 'tmux', 'display-popup', '-E', '-w', '80%', '-h', '75%', host .. '/.local/bin/sensei-project-picker' })
  else
    vim.notify('Run sensei-dev open PATH or use your terminal project picker.')
  end
end, 'Saved projects')
key('<leader>ac', function() launcher({ 'agent', 'codex', require('sensei.environment').profile().root }) end, 'Codex companion')
key('<leader>aa', function() launcher({ 'agent', 'claude', require('sensei.environment').profile().root }) end, 'Claude companion')
key('<leader>ay', function()
  local start, finish = require('sensei.knowledge').capture_range()
  local p = require('sensei.environment').profile()
  local text = ('Project: %s\nEnvironment: %s\nFile: %s:%d-%d\n\n%s'):format(p.root, require('sensei.environment').label(), vim.api.nvim_buf_get_name(0), start, finish,
    table.concat(vim.api.nvim_buf_get_lines(0, start - 1, finish, false), '\n'))
  vim.fn.setreg('+', text)
  vim.notify('Context copied; paste it into the agent when ready.')
end, 'Copy context (never submit)', { 'n', 'x' })
key('<leader>hl', function() require('sensei.learning').open('guide') end, 'Learning field guide')
key('<leader>hn', function() require('sensei.learning').open('note') end, 'Project scratchpad')
key('<leader>ha', function() require('sensei.learning').open('review') end, 'Learn from this code', { 'n', 'x' })
key('<leader>hd', function() require('sensei.learning').docs() end, 'Official docs lookup')
key('<leader>hs', function() require('sensei.knowledge').open('draw') end, 'Draw in Obsidian')
key('<leader>kc', function() require('sensei.knowledge').open('canvas') end, 'Project Canvas')
key('<leader>ko', function() require('sensei.knowledge').open('open') end, 'Project in Obsidian')
key('<leader>kp', function() require('sensei.knowledge').open('project') end, 'Project knowledge page')
key('<leader>kd', function() require('sensei.knowledge').open('daily') end, 'Daily engineering log')
key('<leader>kB', function() require('sensei.knowledge').open('base') end, 'Engineering Bases')
key('<leader>kS', function() require('sensei.knowledge').search_all() end, 'Search all connected vaults')
key('<leader>ht', '<cmd>Tutor<cr>', 'Vim tutor')
key('<leader>pD', function() launcher({ 'doctor', require('sensei.environment').profile().root }) end, 'Tool doctor')
key('<leader>gy', function() launcher({ 'learn', require('sensei.environment').profile().root, '--diff' }) end, 'Capture diff for learning')

vim.api.nvim_create_user_command('DevVaultsReload', function()
  if not package.loaded.obsidian then require('lazy').load({ plugins = { 'obsidian.nvim' } }) end
  local specs = require('sensei.knowledge').config().vaults or {}
  if #specs > 0 then require('obsidian.workspace').setup(specs) end
  vim.notify(('Discovered %d vaults'):format(#specs))
end, { desc = 'Discover newly registered Obsidian vaults without restarting' })
