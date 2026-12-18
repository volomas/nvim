-- debug.lua
--
-- Shows how to use the DAP plugin to debug your code.
--
-- Primarily focused on configuring the debugger for Go, but can
-- be extended to other languages as well. That's why it's called
-- kickstart.nvim and not kitchen-sink.nvim ;)

return {
  -- NOTE: Yes, you can install new plugins here!
  'mfussenegger/nvim-dap',
  -- NOTE: And you can specify dependencies as well
  dependencies = {
    -- Minimalist debugger UI (replaces nvim-dap-ui)
    {
      'igorlfs/nvim-dap-view',
      version = '1.*',
      cmd = {
        'DapViewOpen',
        'DapViewClose',
        'DapViewToggle',
        'DapViewWatch',
        'DapViewJump',
        'DapViewShow',
        'DapViewHover',
      },
      ---@module 'dap-view'
      ---@type dapview.Config
      opts = {
        -- Managed via dap.listeners below so `noDebug = true` runs (e.g. intellij-lsp
        -- Run Test / Run Main) don't pop open the debugger UI.
        auto_toggle = false,
        winbar = {
          controls = {
            enabled = true,
          },
        },
        virtual_text = {
          enabled = true,
        },
      },
    },

    -- Installs the debug adapters for you
    'mason-org/mason.nvim',
    'jay-babu/mason-nvim-dap.nvim',

    -- Add your own debuggers here
    'leoluz/nvim-dap-go',
  },
  keys = {
    -- Run/debug keymaps matching ideavimrc \-prefix pattern
    {
      '<F5>',
      function()
        require('dap').continue()
      end,
      desc = 'Debug: Start/Continue',
    },
    {
      '<F1>',
      function()
        require('dap').step_into()
      end,
      desc = 'Debug: Step Into',
    },
    {
      '<F2>',
      function()
        require('dap').step_over()
      end,
      desc = 'Debug: Step Over',
    },
    {
      '<F3>',
      function()
        require('dap').step_out()
      end,
      desc = 'Debug: Step Out',
    },
    -- \b = ToggleLineBreakpoint (matches ideavimrc)
    {
      '\\b',
      function()
        require('dap').toggle_breakpoint()
      end,
      desc = 'Debug: Toggle Breakpoint',
    },
    -- \B = conditional breakpoint
    {
      '\\B',
      function()
        require('dap').set_breakpoint(vim.fn.input 'Breakpoint condition: ')
      end,
      desc = 'Debug: Set Conditional Breakpoint',
    },
    -- \u (global rerun across neotest and DAP) lives in lua/keymaps.lua
    -- \f = ChooseRunConfiguration (matches ideavimrc)
    {
      '\\f',
      function()
        require('dap').continue { new = true }
      end,
      desc = 'Debug: Pick Run Configuration',
    },
    -- \t = ActivateRunToolWindow / toggle DAP View (matches ideavimrc)
    {
      '\\t',
      function()
        require('dap-view').toggle(true)
      end,
      desc = 'Debug: Toggle DAP View',
    },
    -- Keep F7 as an alias for DAP View toggle
    {
      '<F7>',
      function()
        require('dap-view').toggle(true)
      end,
      desc = 'Debug: Toggle DAP View',
    },
  },
  config = function()
    local dap = require 'dap'

    require('mason-nvim-dap').setup {
      -- Makes a best effort to setup the various debuggers with
      -- reasonable debug configurations
      automatic_installation = true,

      -- You can provide additional configuration to the handlers,
      -- see mason-nvim-dap README for more information
      handlers = {
        function(config)
          require('mason-nvim-dap').default_setup(config)
        end,
        -- nvim-dap-go owns Go's adapter and configurations (avoid duplicate `Delve:` entries)
        delve = function() end,
      },

      -- You'll need to check that you have the required things installed
      -- online, please don't ask me how to install them :)
      ensure_installed = {
        -- Update this to ensure that you have the debuggers for the langs you want
        'delve',
        -- java-debug-adapter and java-test are installed via mason-tool-installer
        -- and configured in ftplugin/java.lua via nvim-jdtls
      },
    }

    -- Auto-toggle nvim-dap-view only for actual debug sessions (skip `noDebug = true`
    -- runs such as intellij-lsp.nvim's Run Test / Run Main, which use DAP as transport).
    local function is_debug_session(session)
      return not (session and session.config and session.config.noDebug)
    end
    for _, event in ipairs { 'attach', 'launch' } do
      dap.listeners.before[event]['dap-view-auto-toggle'] = function(session)
        if is_debug_session(session) then
          require('dap-view').open()
        end
      end
    end
    for _, event in ipairs { 'event_terminated', 'disconnect' } do
      dap.listeners.before[event]['dap-view-auto-toggle'] = function(session)
        if is_debug_session(session) and vim.tbl_count(dap.sessions()) <= 1 then
          require('dap-view').close(true)
        end
      end
    end

    -- Track standalone DAP sessions so global `\u` reruns whichever ran last
    -- (neotest test or standalone DAP). neotest's DAP strategy registers a
    -- `neotest_*` output listener before event_initialized, so skip those.
    dap.listeners.after.event_initialized['last_run_tracker'] = function()
      for k in pairs(dap.listeners.after.event_output or {}) do
        if type(k) == 'string' and vim.startswith(k, 'neotest_') then
          return
        end
      end
      require('custom.test_runner').record_dap_run()
    end

    -- Discover `package main` directories in the current Go module so main() can
    -- be launched even when the cursor is in another package (e.g. internal/...).
    local function pick_main_package()
      return coroutine.create(function(co)
        local root = vim.fs.root(0, { 'go.mod', '.git' }) or vim.fn.getcwd()
        vim.system({ 'rg', '--files-with-matches', '--glob', '*.go', '--glob', '!*_test.go', '^package main\\b', root }, { text = true }, function(res)
          vim.schedule(function()
            local seen, dirs = {}, {}
            if res.code == 0 and res.stdout then
              for file in res.stdout:gmatch '[^\r\n]+' do
                local dir = vim.fs.dirname(file)
                if not seen[dir] then
                  seen[dir] = true
                  table.insert(dirs, dir)
                end
              end
            end
            table.sort(dirs)

            if #dirs == 0 then
              vim.notify('No package main found under ' .. root, vim.log.levels.WARN)
              coroutine.resume(co, dap.ABORT)
              return
            end
            if #dirs == 1 then
              coroutine.resume(co, dirs[1])
              return
            end

            vim.ui.select(dirs, {
              prompt = 'Select Go main package:',
              format_item = function(dir)
                if dir == root then
                  return '.'
                end
                local rel = vim.fs.relpath(root, dir)
                return rel and ('./' .. rel) or dir
              end,
            }, function(choice)
              coroutine.resume(co, choice or dap.ABORT)
            end)
          end)
        end)
      end)
    end

    local function prompt_remote_addr()
      return coroutine.create(function(co)
        vim.ui.input({ prompt = 'Delve address ([host:]port): ', default = '127.0.0.1:2345' }, function(input)
          if not input or vim.trim(input) == '' then
            coroutine.resume(co, dap.ABORT)
            return
          end
          coroutine.resume(co, vim.trim(input))
        end)
      end)
    end

    -- Install golang specific config
    local dap_go = require 'dap-go'
    dap_go.setup {
      delve = {
        -- On Windows delve must be run attached or it crashes.
        -- See https://github.com/leoluz/nvim-dap-go/blob/main/README.md#configuring
        detached = vim.fn.has 'win32' == 0,
      },
      dap_configurations = {
        {
          type = 'go',
          name = 'Debug Package (Arguments)',
          request = 'launch',
          program = '${fileDirname}',
          args = dap_go.get_arguments,
          outputMode = 'remote',
        },
        {
          type = 'go',
          name = 'Debug Main (pick package)',
          request = 'launch',
          program = pick_main_package,
          outputMode = 'remote',
        },
        {
          type = 'go',
          name = 'Attach remote (headless dlv)',
          mode = 'remote',
          request = 'attach',
          port = prompt_remote_addr,
        },
      },
    }

    -- nvim-dap-go's adapter always spawns a local `dlv dap` executable, even when
    -- `mode = 'remote'` and a port are given. For remote/headless sessions
    -- (`dlv debug --headless --listen=127.0.0.1:2345 --api-version=2 ...`),
    -- connect directly over TCP without spawning a conflicting local `dlv`.
    local dap_go_adapter = dap.adapters.go
    dap.adapters.go = function(callback, client_config)
      if client_config.mode == 'remote' then
        local host = client_config.host or '127.0.0.1'
        local port = client_config.port or 2345
        if type(port) == 'string' then
          local h, p = port:match '^([^:]*):(%d+)$'
          if p then
            if h ~= '' then
              host = h
            end
            port = tonumber(p)
          else
            port = tonumber(port) or 2345
          end
        end
        -- Normalize so Delve's DAP attach request receives string host and integer port
        client_config.host = host
        client_config.port = port
        callback {
          type = 'server',
          host = host,
          port = port,
        }
        return
      end
      dap_go_adapter(callback, client_config)
    end
  end,
}

-- vim: ts=2 sts=2 sw=2 et
