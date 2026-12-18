return {
  {
    'nvim-neotest/neotest',
    dependencies = {
      'nvim-neotest/nvim-nio',
      'nvim-lua/plenary.nvim',
      'antoinemadec/FixCursorHold.nvim',
      'nvim-treesitter/nvim-treesitter',
      -- Go adapter
      'fredrikaverpil/neotest-golang',
    },
    keys = {
      {
        '\\r',
        function()
          require('custom.test_runner').run()
        end,
        desc = 'Run: Nearest Test',
      },
      {
        '\\R',
        function()
          require('custom.test_runner').run_file()
        end,
        desc = 'Run: Test File',
      },
      {
        '\\d',
        function()
          require('custom.test_runner').run { strategy = 'dap' }
        end,
        desc = 'Debug: Nearest Test',
      },
      {
        '\\D',
        function()
          require('custom.test_runner').run_file { strategy = 'dap' }
        end,
        desc = 'Debug: Test File',
      },
      {
        '\\p',
        function()
          require('custom.test_runner').run_package()
        end,
        desc = 'Run: Package / Directory Tests',
      },
      {
        '<leader>ts',
        function()
          require('neotest').summary.toggle()
        end,
        desc = 'Toggle test summary',
      },
      {
        '<leader>to',
        function()
          require('neotest').output_panel.toggle()
        end,
        desc = 'Toggle test output panel',
      },
      {
        '<leader>tO',
        function()
          require('neotest').output.open { enter = true, auto_close = true }
        end,
        desc = 'Show test output popup',
      },
    },
    config = function()
      require('neotest').setup {
        adapters = {
          require 'neotest-golang' {
            go_test_args = { '-v', '-race', '-count=1' },
            dap_mode = 'dap-go',
            testify_enabled = true,
          },
        },
      }
    end,
  },
}
-- vim: ts=2 sts=2 sw=2 et
