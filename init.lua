-- Config started from kickstart.nvim (https://github.com/nvim-lua/kickstart.nvim)

-- Set <space> as the leader key
-- See `:help mapleader`
--  NOTE: Must happen before plugins are loaded (otherwise wrong leader will be used)
vim.g.mapleader = ' '
vim.g.maplocalleader = ' '
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1
-- Keep oil.nvim as the directory browser over Neovim 0.13's built-in `dir` plugin
vim.g.loaded_nvim_dir_plugin = 1

-- Detect zsh C-x C-e temp files as bash so LSP/completion works
vim.filetype.add {
  pattern = {
    ['.*/tmp/zsh.*'] = 'bash',
    ['.*/tmp/bash%-fc.*'] = 'bash',
  },
}

-- folding (LSP servers with textDocument/foldingRange override this in lspconfig.lua)
vim.api.nvim_create_autocmd('FileType', {
  group = vim.api.nvim_create_augroup('treesitter-folding', { clear = true }),
  callback = function()
    local language = vim.treesitter.language.get_lang(vim.bo.filetype)
    if language and vim.treesitter.language.add(language) then
      vim.wo.foldmethod = 'expr'
      vim.wo.foldexpr = vim.treesitter.foldexpr
    else
      vim.wo.foldmethod = 'syntax'
    end
  end,
})

-- to make sign bar and numbers bar bg transparent
local side = vim.api.nvim_create_augroup('transparentBg', { clear = true })
vim.api.nvim_create_autocmd('ColorScheme', {
  callback = function()
    -- match Normal's bg instead of NONE so the terminal bg never bleeds through when switching themes
    local bg = vim.api.nvim_get_hl(0, { name = 'Normal', link = false }).bg
    for _, group in ipairs { 'SignColumn', 'LineNr', 'GitSignsAdd', 'GitSignsChange', 'GitSignsDelete' } do
      local hl = vim.api.nvim_get_hl(0, { name = group, link = false })
      hl.bg = bg
      vim.api.nvim_set_hl(0, group, hl)
    end

    -- IntelliJ New UI gutter: dim numbers, softer highlight on the cursor line
    local dark = vim.o.background == 'dark'
    local function set_fg(group, fg)
      local hl = vim.api.nvim_get_hl(0, { name = group, link = false })
      hl.fg = fg
      vim.api.nvim_set_hl(0, group, hl)
    end
    set_fg('LineNr', dark and '#4B5059' or '#AEB3C2')
    set_fg('CursorLineNr', dark and '#A1A3AB' or '#767A8A')
    -- muted git bar colours (IntelliJ-like) instead of the theme's bright pastels
    set_fg('GitSignsAdd', '#5F9E6A')
    set_fg('GitSignsChange', '#4A88C7')
    set_fg('GitSignsDelete', '#C75450')
    -- hairline right margin (virt-column.nvim)
    vim.api.nvim_set_hl(0, 'VirtColumn', { fg = dark and '#393B40' or '#DFE1E5' })

    -- C/C++ fixes. neodarcula only defines the @lsp.type.* groups that Java's
    -- jdtls emits, so in C two tokens land on colours the theme never meant for
    -- them: @type.builtin -> nvim default link -> Special (olive) and
    -- @lsp.type.macro -> nvim default link -> @constant (purple).
    -- Follow IntelliJ instead: builtin types (int, char, ...) use the keyword
    -- hue, function-like macros (assert, ...) the annotation yellow #B3AE60, and
    -- numeric literals its teal tone.
    vim.api.nvim_set_hl(0, '@type.builtin', { link = '@keyword' })
    vim.api.nvim_set_hl(0, '@lsp.type.macro', { link = '@attribute' })
    if dark then
      for _, group in ipairs { '@number', '@lsp.type.number' } do
        set_fg(group, '#2AACB8')
      end
    end

    -- Java (jdtls). IntelliJ Darcula draws static final fields in purple italic
    -- and method parameters in purple. jdtls emits language-scoped semantic
    -- token groups (`@lsp.typemod.property.<mod>.java` at priority 127), so
    -- defining the fully-qualified name wins for Java only: locals, instance
    -- fields and other languages stay as they are. Re-applied on every
    -- ColorScheme because plugins reset groups.
    if dark then
      local java_purple = '#D7A1F0'
      -- static final field: the token carries both static and readonly modifiers
      local constants = {
        '@lsp.typemod.property.static.java',
        '@lsp.typemod.property.readonly.java',
        '@constant.java', -- treesitter fallback for SCREAMING_SNAKE constants
      }
      for _, group in ipairs(constants) do
        vim.api.nvim_set_hl(0, group, { fg = java_purple, italic = true })
      end
      -- Method parameters cannot be a plain semantic-token group: jdtls types
      -- them exactly like lambda parameters, and IntelliJ colours only the
      -- former. ftplugin/java.lua marks the tokens itself with this group.
      vim.api.nvim_set_hl(0, 'IntelliJJavaParameter', { fg = java_purple })
    end
  end,
  group = side,
  pattern = '*',
})

-- Set to true if you have a Nerd Font installed and selected in the terminal
vim.g.have_nerd_font = true

-- [[ Setting options ]]
require 'options'

-- [[ Install `lazy.nvim` plugin manager ]]
require 'lazy-bootstrap'

-- [[ Configure and install plugins ]]
require 'lazy-plugins'

-- [[ Basic Keymaps ]]
require 'keymaps'

-- neodarcula draws window separators in gray (#808080), which is harsh on the
-- dark bg; use JetBrains New UI's border tone instead. Re-applied on every :Dark.
vim.api.nvim_create_autocmd('ColorScheme', {
  group = vim.api.nvim_create_augroup('custom-win-separator', { clear = true }),
  pattern = 'neodarcula',
  callback = function()
    vim.api.nvim_set_hl(0, 'WinSeparator', { fg = '#393B40', bg = 'NONE' })
  end,
})

-- theme commands (:Dark, :Light, :LightNext, :LightTheme) live in lua/themes.lua
require('themes').setup()

-- dark theme by default
vim.cmd [[Dark]]

-- The line beneath this is called `modeline`. See `:help modeline`
-- vim: ts=2 sts=2 sw=2 et
