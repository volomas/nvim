-- [[ Basic Keymaps ]]

vim.keymap.set({'n'}, '<leader>q', '<cmd>qa<CR>', {desc = 'Quit all'});
-- Keymaps for better default experience
-- See `:help vim.keymap.set()`
vim.keymap.set({ 'n', 'v' }, '<Space>', '<Nop>', { silent = true })

-- Remap for dealing with word wrap
vim.keymap.set('n', 'k', "v:count == 0 ? 'gk' : 'k'", { expr = true, silent = true })
vim.keymap.set('n', 'j', "v:count == 0 ? 'gj' : 'j'", { expr = true, silent = true })

-- Diagnostic keymaps
-- Note: [d and ]d are now default mappings in Neovim 0.12
vim.keymap.set('n', 'ge', function() vim.diagnostic.jump { count = 1 } end, { desc = 'Go to next diagnostic message' })
vim.keymap.set('n', 'gE', function() vim.diagnostic.jump { count = -1 } end, { desc = 'Go to previous diagnostic message' })
vim.keymap.set('n', '<leader>E', vim.diagnostic.open_float, { desc = 'Open floating diagnostic message' })
vim.keymap.set('n', '<leader>dl', vim.diagnostic.setloclist, { desc = 'Open diagnostics list' })

-- Go-to navigation aliases matching ideavimrc (<leader>g* pattern)
-- These complement the existing gd/gr/gI/etc. mappings set in lspconfig.lua on LspAttach
-- They are set globally here so which-key shows them; lspconfig sets buffer-local variants
vim.keymap.set('n', '<leader>gi', function()
  require('telescope.builtin').lsp_implementations()
end, { desc = '[G]oto [I]mplementation' })

vim.keymap.set('n', '<leader>gu', function()
  require('telescope.builtin').lsp_references()
end, { desc = '[G]oto [U]sages / References' })

vim.keymap.set('n', '<leader>gy', function()
  require('telescope.builtin').lsp_type_definitions()
end, { desc = '[G]oto t[Y]pe definition' })

-- <leader>c = Go to Class (workspace symbols, matching ideavimrc GotoClass)
vim.keymap.set('n', '<leader>c', function()
  require('telescope.builtin').lsp_workspace_symbols { query = '', symbols = { 'class', 'interface', 'enum', 'struct' } }
end, { desc = '[C]lass / Go to Class' })

vim.keymap.set('n', '\\\\', ':noh<CR>', { noremap = true })
vim.keymap.set('n', '\\u', function()
  require('custom.test_runner').run_last()
end, { desc = 'Run: Rerun Last Test / Debug' })
vim.keymap.set('n', '\\s', function()
  require('custom.test_runner').stop()
end, { desc = 'Run: Stop Test / Debug' })
-- <C-l> (default :help mcursor-clear) is taken by tmux.nvim pane navigation, so <Esc> also clears multicursors
local mcursor_ns = vim.api.nvim_create_namespace 'nvim.multicursor'
vim.keymap.set('n', '<Esc>', function()
  vim.cmd.nohlsearch()
  vim.api.nvim_buf_clear_namespace(0, mcursor_ns, 0, -1)
end, { desc = 'Clear search highlight and multicursors' })
vim.keymap.set('n', '<C-d>', '<C-d>zz')
vim.keymap.set('n', '<C-u>', '<C-u>zz')
vim.keymap.set('n', 'n', 'nzzzv')
vim.keymap.set('n', 'N', 'Nzzzv')
vim.keymap.set('n', '<C-f>', '<cmd>silent !tmux neww tmux-sessionizer<CR>')
vim.keymap.set('x', '<leader>p', [["_dP]])
vim.keymap.set('n', '<leader>1', '1gt')
vim.keymap.set('n', '<leader>2', '2gt')
vim.keymap.set('n', '<leader>3', '3gt')
vim.keymap.set('n', '<leader>4', '4gt')
vim.keymap.set('n', '<leader>5', '5gt')
vim.keymap.set('n', '<C-q>', '<cmd>qa<CR>', { desc = 'Quit all' })
-- alternate file mapping on backspace
vim.keymap.set('n', '<BS>', '<C-^>')

-- repeatble indent in visual mode
vim.keymap.set('x', '>', [[>gv]])
vim.keymap.set('x', '<', [[<gv]])

-- Toggle file explorer (oil): opens the current file's directory in this window
vim.keymap.set('n', '<leader>e', function()
  if vim.bo.filetype == 'oil' then
    require('oil').close()
  else
    vim.cmd 'Oil'
  end
end, { desc = 'Toggle file explorer' })

-- `-` opens the explorer from a normal buffer. Inside oil the buffer-local
-- mapping from oil itself wins, so `-` still means "go to parent directory".
vim.keymap.set('n', '-', '<CMD>Oil<CR>', { desc = 'Open file explorer' })

-- Rename the current file through LSP, so servers that support
-- workspace/willRenameFiles (jdtls) can update classes/imports.
-- rF, because <leader>rf is taken by the Java extract-constant refactor.
vim.keymap.set('n', '<leader>rF', function()
  require('snacks').rename.rename_file()
end, { desc = '[R]ename [F]ile' })

-- Comment toggle (using built-in gc/gcc from Neovim 0.10+)
vim.keymap.set('n', '<C-_>', 'gcc', { remap = true, desc = 'Toggle comment' })
vim.keymap.set('x', '<C-_>', 'gc', { remap = true, desc = 'Toggle comment' })

-- esc in terminal mode
-- vim.keymap.set('t', '<Esc>', [[<C-\><C-n>]], { noremap = true })

-- [[ Basic Autocommands ]]
--  See `:help lua-guide-autocommands`

-- Highlight when yanking or putting text
--  See `:help vim.hl.hl_op()`
vim.api.nvim_create_autocmd({ 'TextYankPost', 'TextPutPost' }, {
  desc = 'Highlight when yanking or putting text',
  group = vim.api.nvim_create_augroup('kickstart-highlight-op', { clear = true }),
  callback = function()
    vim.hl.hl_op()
  end,
})

-- Restore the last cursor position when reopening a file
vim.api.nvim_create_autocmd('BufReadPost', {
  desc = 'Restore last cursor position',
  group = vim.api.nvim_create_augroup('restore-cursor', { clear = true }),
  callback = function(event)
    if vim.bo[event.buf].filetype:match 'commit' then
      return
    end
    local mark = vim.api.nvim_buf_get_mark(event.buf, '"')
    if mark[1] > 0 and mark[1] <= vim.api.nvim_buf_line_count(event.buf) then
      pcall(vim.api.nvim_win_set_cursor, 0, mark)
    end
  end,
})

-- Fallback check for external file changes (Neovim 0.13 'autoread' uses OS
-- filewatchers, but FocusGained catches atomic rewrites or watcher limits)
vim.api.nvim_create_autocmd({ 'FocusGained', 'BufEnter', 'TermLeave' }, {
  desc = 'Check for external file changes',
  group = vim.api.nvim_create_augroup('auto-checktime', { clear = true }),
  callback = function()
    if vim.fn.getcmdwintype() == '' then
      vim.cmd.checktime()
    end
  end,
})

-- Protect stdlib, toolchains, and package caches from accidental edits (e.g. after gd)
local readonly_roots = {
  '/opt/homebrew/Cellar',
  '/usr/local/Cellar',
  '/usr/local/go',
  vim.fn.expand '~/go/pkg/mod',
  vim.fn.expand '~/.sdkman/candidates',
  vim.fn.expand '~/.m2/repository',
  vim.fn.expand '~/.gradle/caches',
}
for _, env_path in ipairs { vim.env.GOROOT, vim.env.GOMODCACHE } do
  if env_path and env_path ~= '' then
    table.insert(readonly_roots, env_path)
  end
end
if vim.env.GOPATH and vim.env.GOPATH ~= '' then
  for _, dir in ipairs(vim.split(vim.env.GOPATH, ':', { trimempty = true })) do
    table.insert(readonly_roots, dir .. '/pkg/mod')
  end
end

local readonly_prefixes = {}
for _, root in ipairs(readonly_roots) do
  local resolved = vim.uv.fs_realpath(root) or root
  if not vim.endswith(resolved, '/') then
    resolved = resolved .. '/'
  end
  table.insert(readonly_prefixes, resolved)
end

vim.api.nvim_create_autocmd('BufReadPost', {
  desc = 'Mark stdlib and external package cache files as non-modifiable',
  group = vim.api.nvim_create_augroup('readonly-external-libs', { clear = true }),
  callback = function(event)
    local path = vim.uv.fs_realpath(event.match) or event.match
    for _, prefix in ipairs(readonly_prefixes) do
      if vim.startswith(path, prefix) then
        vim.bo[event.buf].readonly = true
        vim.bo[event.buf].modifiable = false
        return
      end
    end
  end,
})

-- vim: ts=2 sts=2 sw=2 et
