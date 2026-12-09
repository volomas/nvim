-- Thin coordinator over built-in neotest + nvim-dap.
--
-- Keeps `\u` (rerun last) and `\s` (stop) working from ANY buffer across both
-- neotest (including `\d`/`\D` test debugging) and standalone DAP sessions,
-- while delegating all UI to neotest's built-in summary / output / output_panel.
local M = {}

--- Tracks what ran most recently for global `\u` / `\s`: `'test'` or `'dap'`.
---@type 'test'|'dap'|nil
local last_kind

--- Record that a standalone (non-neotest) DAP session was launched.
function M.record_dap_run()
  last_kind = 'dap'
end

--- Run tests for `args` (same shapes as `require('neotest').run.run`).
---@param args? string|table
function M.run(args)
  last_kind = 'test'
  require('neotest').run.run(args)
end

--- Run all tests in the current file.
---@param opts? table
function M.run_file(opts)
  local file = vim.fn.expand '%:p'
  if file == '' then
    vim.notify('No file in current buffer', vim.log.levels.WARN)
    return
  end
  if opts and not vim.tbl_isempty(opts) then
    local args = vim.deepcopy(opts)
    args[1] = file
    M.run(args)
  else
    M.run(file)
  end
end

--- Resolve directory for the current buffer (normal file, oil, or cwd fallback).
local function current_dir()
  if vim.bo.filetype == 'oil' then
    local ok, oil = pcall(require, 'oil')
    if ok then
      local dir = oil.get_current_dir()
      if dir and dir ~= '' then
        return dir:gsub('/$', '')
      end
    end
  end
  local name = vim.api.nvim_buf_get_name(0)
  if name ~= '' and vim.bo.buftype == '' then
    return vim.fn.fnamemodify(name, ':p:h')
  end
  return vim.fn.getcwd()
end

--- Run all tests in the current package / directory.
---@param opts? table
function M.run_package(opts)
  local dir = current_dir()
  if opts and not vim.tbl_isempty(opts) then
    local args = vim.deepcopy(opts)
    args[1] = dir
    M.run(args)
  else
    M.run(dir)
  end
end

--- Global `\u`: rerun whichever ran most recently (last neotest run or last
--- standalone DAP session), regardless of the current buffer.
function M.run_last()
  if last_kind == 'dap' then
    require('dap').run_last()
    return
  end

  if package.loaded['neotest'] then
    local n = require 'neotest'
    if n.run.get_last_run() then
      last_kind = 'test'
      n.run.run_last()
      return
    end
  end

  if package.loaded['dap'] then
    require('dap').run_last()
    return
  end

  vim.notify('No test or debug session run yet', vim.log.levels.WARN)
end

--- Stop or detach the active DAP session (detach attached sessions without
--- killing externally started servers like `dlv --headless --accept-multiclient`).
local function stop_dap()
  if not package.loaded['dap'] then
    return false
  end
  local dap = require 'dap'
  local session = dap.session()
  if not session then
    return false
  end
  if session.config and session.config.request == 'attach' then
    dap.disconnect { terminateDebuggee = false }
  else
    dap.terminate()
  end
  return true
end

--- Global `\s`: stop the active test run or DAP session from any buffer.
function M.stop()
  if last_kind == 'dap' and stop_dap() then
    return
  end

  if package.loaded['neotest'] then
    local n = require 'neotest'
    local pos_id, last_args = n.run.get_last_run()
    if pos_id then
      n.run.stop { pos_id, adapter = last_args and last_args.adapter }
      return
    end
  end

  if stop_dap() then
    return
  end

  vim.notify('No running test or debug session', vim.log.levels.WARN)
end

--- Attach buffer-local run/debug keymaps (leaves `\u` and `\s` global).
---@param buf integer
function M.attach(buf)
  local map = function(lhs, rhs, desc)
    vim.keymap.set('n', lhs, rhs, { buffer = buf, desc = desc })
  end

  map('\\r', function()
    M.run()
  end, 'Run: Nearest Test')
  map('\\R', function()
    M.run_file()
  end, 'Run: Test File')
  map('\\d', function()
    M.run { strategy = 'dap' }
  end, 'Debug: Nearest Test')
  map('\\D', function()
    M.run_file { strategy = 'dap' }
  end, 'Debug: Test File')
  map('\\p', function()
    M.run_package()
  end, 'Run: Package / Directory Tests')
end

return M

-- vim: ts=2 sts=2 sw=2 et
