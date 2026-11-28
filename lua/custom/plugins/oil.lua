return {
  'stevearc/oil.nvim',
  lazy = false,
  dependencies = {
    'nvim-tree/nvim-web-devicons',
    'refractalize/oil-git-status.nvim',
  },
  config = function()
    -- nvim-tree used to suppress netrw; keep it off now that it is gone.
    vim.g.loaded_netrw = 1
    vim.g.loaded_netrwPlugin = 1
    require('oil').setup {
      default_file_explorer = true,
      columns = { 'icon' },
      view_options = {
        show_hidden = true,
      },
      -- oil-git-status draws two sign columns: index and working tree.
      win_options = {
        signcolumn = 'yes:2',
      },
      keymaps = {
        ['<leader>e'] = 'actions.close',
      },
    }
    -- Must run after oil's setup: it validates oil's win_options.signcolumn.
    require('oil-git-status').setup()
  end,
}
-- vim: ts=2 sts=2 sw=2 et
