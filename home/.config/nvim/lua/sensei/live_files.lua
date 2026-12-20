-- Listen only to directories containing loaded files. External writes never save a buffer.
local M = {}

function M.setup()
  local watchers, pending, deferred = {}, {}, {}
  local group = vim.api.nvim_create_augroup('SenseiLiveFiles', { clear = true })
  local function check(buf)
    if not vim.api.nvim_buf_is_loaded(buf) or vim.bo[buf].modified then
      deferred[buf] = nil
      return
    end
    local mode = vim.api.nvim_get_mode().mode
    if mode == 'c' or mode:sub(1, 1) == 'i' or vim.fn.getcmdwintype() ~= '' then
      deferred[buf] = true
      return
    end
    deferred[buf] = nil
    vim.cmd.checktime({ args = { tostring(buf) } })
  end
  local function unwatch(buf)
    deferred[buf] = nil
    for directory, entry in pairs(watchers) do
      entry.buffers[buf] = nil
      if not next(entry.buffers) then
        entry.handle:stop()
        entry.handle:close()
        watchers[directory] = nil
      end
    end
  end
  vim.api.nvim_create_autocmd({ 'BufReadPost', 'BufNewFile', 'BufFilePost' }, {
    group = group,
    callback = function(event)
      unwatch(event.buf)
      if vim.bo[event.buf].buftype ~= '' then return end
      local path = vim.api.nvim_buf_get_name(event.buf)
      if path == '' or path:find('://', 1, true) then return end
      path = vim.uv.fs_realpath(path) or path
      local directory, filename = vim.fs.dirname(path), vim.fs.basename(path)
      if not watchers[directory] then
        local handle = vim.uv.new_fs_event()
        if not handle then return end
        local entry = { handle = handle, buffers = {} }
        local started = handle:start(directory, {}, function(err, changed)
          if err then return end
          vim.schedule(function()
            for buf, name in pairs(entry.buffers) do
              if (not changed or changed == name) and not pending[buf] then
                pending[buf] = true
                vim.defer_fn(function()
                  pending[buf] = nil
                  if not vim.api.nvim_buf_is_loaded(buf) or not entry.buffers[buf] then return end
                  check(buf)
                end, 120)
              end
            end
          end)
        end)
        if not started then handle:close(); return end
        watchers[directory] = entry
      end
      watchers[directory].buffers[event.buf] = filename
    end,
  })
  vim.api.nvim_create_autocmd({ 'InsertLeave', 'CmdlineLeave', 'CmdwinLeave' }, {
    group = group, callback = function()
      vim.schedule(function()
        for buf in pairs(deferred) do check(buf) end
      end)
    end,
  })
  vim.api.nvim_create_autocmd({ 'BufUnload', 'BufWipeout' }, {
    group = group, callback = function(event) unwatch(event.buf) end,
  })
  vim.api.nvim_create_autocmd('VimLeavePre', {
    group = group, callback = function()
      for _, entry in pairs(watchers) do entry.handle:close() end
      watchers = {}
    end,
  })
end

return M
