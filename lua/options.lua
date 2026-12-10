-- [[ Setting options ]]
-- See `:help vim.o`

vim.g.editorconfig = true

-- Set highlight on search
vim.o.hlsearch = true
vim.o.incsearch = true

-- Make line numbers default
vim.o.number = true
vim.o.relativenumber = true
vim.o.scrolloff = 8
-- Allow keeping 'scrolloff' padding even at the end of a file (new in 0.13)
vim.o.scrolloffpad = 1
vim.o.colorcolumn = '120'

vim.o.shiftwidth = 4
vim.o.tabstop = 4
vim.o.expandtab = true
vim.o.smarttab = true

-- Enable mouse mode
vim.o.mouse = 'a'

-- Don't show the mode, since it's already in the status line
vim.o.showmode = false

-- Sync clipboard between OS and Neovim.
--  Schedule the setting after `UiEnter` because it can increase startup-time.
--  Remove this option if you want your OS clipboard to remain independent.
--  See `:help 'clipboard'`
vim.schedule(function()
  vim.o.clipboard = 'unnamedplus'
end)

-- Enable break indent
vim.o.breakindent = true

-- Save undo history
vim.o.undofile = true

-- Case-insensitive searching UNLESS \C or one or more capital letters in the search term
vim.o.ignorecase = true
vim.o.smartcase = true

-- Keep signcolumn on by default
vim.o.signcolumn = 'yes'

-- IntelliJ-style gutter: numbers first, signs (thin git bar) between numbers and text
vim.o.numberwidth = 2
-- %l left-aligns the cursor line when number+relativenumber are both set; print the number ourselves so every row is right-aligned
vim.o.statuscolumn = '%=%{v:relnum ? v:relnum : v:lnum} %s'

-- Decrease update time
vim.o.updatetime = 250

-- Decrease mapped sequence wait time
vim.o.timeoutlen = 300

-- Configure how new splits should be opened
vim.o.splitright = true
vim.o.splitbelow = true
-- Keep the text in place when splits open/close instead of scrolling it
vim.o.splitkeep = 'screen'

-- Sets how neovim will display certain whitespace characters in the editor.
--  See `:help 'list'`
--  and `:help 'listchars'`
vim.o.list = false
vim.opt.listchars = { trail = '·', nbsp = '␣' }

-- Preview substitutions live, as you type!
vim.o.inccommand = 'split'

-- Show which line your cursor is on
vim.o.cursorline = true

-- Set completeopt to have a better completion experience
vim.o.completeopt = 'menuone,noselect'

-- Command-line completion: popup menu with fuzzy matching, ranked by best match
-- instead of alphabetically. Fuzzy does not apply to file/dir names or history.
-- See `:help 'wildoptions'` and `:help 'wildmode'`
vim.o.wildoptions = 'pum,fuzzy'
vim.o.wildmode = 'longest:full,full'

-- NOTE: You should make sure your terminal supports this
vim.o.termguicolors = true

-- if performing an operation that would fail due to unsaved changes in the buffer (like `:q`),
-- instead raise a dialog asking if you wish to save the current file(s)
-- See `:help 'confirm'`
vim.o.confirm = true

-- Global floating window border (new in 0.12, replaces per-plugin border config)
vim.o.winborder = 'rounded'

-- Silence undo/redo messages (new 'u' flag in 0.13)
vim.opt.shortmess:append 'u'

-- Native folding defaults (Treesitter fallback in init.lua, LSP folding in lspconfig.lua)
vim.o.foldcolumn = '0'
vim.o.foldlevel = 99
vim.o.foldlevelstart = 99
vim.o.foldenable = true
vim.o.foldtext = ''
vim.opt.fillchars:append {
  eob = ' ',
  fold = ' ',
  foldopen = '',
  foldsep = ' ',
  foldclose = '',
}

-- Experimental 0.13 message/cmdline UI (replaces legacy "Press ENTER" prompt)
vim.opt.messagesopt:append { 'pager:<CR>', 'timeout:4000' }
require('vim._core.ui2').enable {
  enable = true,
  msg = {
    targets = 'cmd',
  },
}

-- .http is detected natively in 0.12; map .rest to the same ft so kulala and
-- tree-sitter queries apply to both.
vim.filetype.add { extension = { rest = 'http' } }

-- vim: ts=2 sts=2 sw=2 et
