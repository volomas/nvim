return {
  'JetBrains/intellij-lsp.nvim',
  dependencies = {
    'mfussenegger/nvim-dap',
  },
  opts = {
    -- Use active $JAVA_HOME (e.g. sdkman) for projects that do not configure their own SDK
    default_sdk = vim.env.JAVA_HOME ~= '' and vim.env.JAVA_HOME or nil,

    -- blink.cmp owns completion and signature help
    autotrigger = false,
    completeopt = false,
    word_triggers = false,
    enter_accepts_completion = false,
    signature_help = false,

    -- Owned by init.lua and kickstart/plugins/lspconfig.lua
    colorscheme = false,
    inlay_hints = false,
    folding = false,
    document_highlight = false,

    -- Avoid clashing with <leader>ts (neotest), <leader>ws (telescope), <leader>rr (refactor),
    -- and kickstart/plugins/debug.lua DAP keymaps; Java buffer maps live in ftplugin/java.lua
    keymaps = false,

    -- Keep telescope-ui-select / standard vim.ui.select behavior
    single_key_select = false,
  },
}
-- vim: ts=2 sts=2 sw=2 et
