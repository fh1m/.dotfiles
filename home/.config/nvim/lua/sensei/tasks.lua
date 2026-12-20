local M = {}
function M.project_templates()
  local templates = {}
  local root = require('sensei.environment').profile().root
  local function register(name, cmd, args, params, errorformat, task_env)
    templates[#templates + 1] = { name = name, params = params,
      builder = function(values)
        local resolved = type(args) == 'function' and args(values or {}) or args
        return { cmd = type(cmd) == 'function' and cmd() or cmd, args = resolved, cwd = root, env = task_env,
          components = { { 'on_output_quickfix', open = false, open_on_match = errorformat ~= nil, errorformat = errorformat, set_diagnostics = false }, 'default' } }
      end }
  end
  local env = require('sensei.environment')
  if vim.bo.filetype == 'python' and vim.api.nvim_buf_get_name(0) ~= '' then
    local file = vim.api.nvim_buf_get_name(0)
    register('Python: current file', env.python, { file })
  end
  if vim.bo.filetype == 'python' or vim.uv.fs_stat(root .. '/pyproject.toml') then
    register('Python: project tests', env.python, { '-m', 'pytest', '-q' })
    register('Python: tests without third-party plugin autoload', env.python, { '-m', 'pytest', '-q' },
      nil, nil, { PYTEST_DISABLE_PLUGIN_AUTOLOAD = '1' })
  end
  local current_file = vim.api.nvim_buf_get_name(0)
  if vim.bo.filetype == 'sh' and current_file ~= '' and vim.fn.executable('shellcheck') == 1 then
    register('Shell: lint current file', 'shellcheck', { '--format=gcc', '--', current_file }, nil,
      '%f:%l:%c: %t%*[^:]: %m')
  end
  if vim.uv.fs_stat(root .. '/.github/workflows') and vim.fn.executable('actionlint') == 1 then
    register('GitHub: lint workflow files', 'actionlint', { '-color=false', '-oneline' }, nil, '%f:%l:%c: %m')
  end
  local go_root = vim.fs.root(0, 'go.mod') or root
  if vim.uv.fs_stat(go_root .. '/go.mod') and vim.fn.executable('go') == 1 then
    register('Go: test packages', 'go', { '-C', go_root, 'test', './...' })
    register('Go: build packages', 'go', { '-C', go_root, 'build', './...' })
    register('Go: vet packages', 'go', { '-C', go_root, 'vet', './...' })
  end
  if vim.fn.executable('colcon') == 1 and vim.uv.fs_stat(root .. '/src') then
    local package = { package = { type = 'string', desc = 'Exact ROS package name (no shell flags)' } }
    register('ROS: build selected package', 'colcon', function(v)
      assert(v.package:match('^[%w_]+$'), 'Use one package name')
      return { 'build', '--packages-select', v.package, '--parallel-workers', '2', '--cmake-args', '-DCMAKE_EXPORT_COMPILE_COMMANDS=ON' }
    end, package)
    register('ROS: test selected package', 'colcon', function(v)
      assert(v.package:match('^[%w_]+$'), 'Use one package name')
      return { 'test', '--packages-select', v.package, '--parallel-workers', '2' }
    end, package)
    register('ROS: test results', 'colcon', { 'test-result', '--verbose' })
    register('ROS: inspect interface', 'ros2', function(v)
      assert(v.interface:match('^[%w_]+/[%w_]+/[%w_]+$'), 'Use package/msg/Name or package/srv/Name')
      return { 'interface', 'show', v.interface }
    end, { interface = { type = 'string', desc = 'package/msg/Name' } })
    local host = vim.env.SENSEI_HOST_HOME or vim.fn.expand('~')
    register('C++: refresh compile database from existing builds', host .. '/.local/bin/sensei-dev', { 'compile-db', root })
  end
  if vim.uv.fs_stat(root .. '/platformio.ini') and vim.fn.executable('pio') == 1 then
    register('PlatformIO: build firmware', 'pio', { 'run' })
    register('PlatformIO: project environments', 'pio', { 'project', 'config' })
    register('PlatformIO: list serial devices', 'pio', { 'device', 'list' })
    register('PlatformIO: generate compilation database', 'pio', { 'run', '-t', 'compiledb' })
  end
  if vim.uv.fs_stat(root .. '/package.json') and vim.fn.executable('npm') == 1 then
    local ok, manifest = pcall(function()
      return vim.json.decode(table.concat(vim.fn.readfile(root .. '/package.json'), '\n'))
    end)
    if not ok or type(manifest) ~= 'table' then manifest = {} end
    for _, script in ipairs({ 'dev', 'build', 'lint', 'test', 'typecheck' }) do
      if type(manifest.scripts) == 'table' and manifest.scripts[script] then
        register('Web: ' .. script, 'npm', { 'run', script })
      end
    end
  end
  if vim.uv.fs_stat(root .. '/.git') and vim.fn.executable('gh') == 1 then
    register('GitHub: recent CI runs', 'gh', { 'run', 'list', '--limit', '15' })
    register('GitHub: current pull request checks', 'gh', { 'pr', 'checks' })
  end
  if vim.uv.fs_stat(root .. '/CMakeLists.txt') then
    register('CMake: configure debug build', 'cmake', { '-S', root, '-B', root .. '/build', '-DCMAKE_BUILD_TYPE=Debug', '-DCMAKE_EXPORT_COMPILE_COMMANDS=ON' })
    register('CMake: build', 'cmake', { '--build', root .. '/build', '--parallel', '2' })
    register('CMake: test', 'ctest', { '--test-dir', root .. '/build', '--output-on-failure' })
  end
  return templates
end

function M.setup()
  local overseer = require('overseer')
  overseer.setup({ templates = { 'builtin' }, task_list = { direction = 'bottom', min_height = 10, max_height = 18 } })
  overseer.register_template({ name = 'Project tools', generator = M.project_templates })
end
return M
