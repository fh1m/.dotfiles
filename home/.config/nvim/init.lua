-- Sensei: the editor is an instrument, not another background service.
vim.g.mapleader = ' '
vim.g.maplocalleader = ','
-- Direct container launches may skip the login shell and its tool paths.
local paths = vim.split(vim.env.PATH or '', ':', { trimempty = true })
local home = vim.fn.expand('~')
for _, dir in ipairs({ home .. '/.local/bin', home .. '/.local/opt/node/bin' }) do
  if vim.fn.isdirectory(dir) == 1 and not vim.tbl_contains(paths, dir) then
    paths[#paths + 1] = dir
  end
end
vim.env.PATH = table.concat(paths, ':')
require('sensei.options')
require('sensei.live_files').setup()
local lazy = vim.fn.stdpath('data') .. '/lazy/lazy.nvim'
if not vim.uv.fs_stat(lazy) then
  local result = vim.fn.system({ 'git', 'clone', '--filter=blob:none', '--branch=stable',
    'https://github.com/folke/lazy.nvim.git', lazy })
  if vim.v.shell_error ~= 0 then error('Could not install lazy.nvim: ' .. result) end
end
vim.opt.rtp:prepend(lazy)
require('lazy').setup({ { import = 'sensei.plugins' } }, {
  lockfile = vim.fn.stdpath('config') .. '/lazy-lock.json',
  checker = { enabled = false }, change_detection = { enabled = false },
  -- No plugin here needs luarocks; without this, checkhealth reports a missing
  -- hererocks/luarocks that nothing uses.
  rocks = { enabled = false },
  install = { colorscheme = { 'sensei' } },
  ui = { border = 'single' },
  performance = { rtp = { disabled_plugins = { 'netrwPlugin', 'matchit' } } },
})
require('sensei.keys')
require('sensei.environment').setup()
