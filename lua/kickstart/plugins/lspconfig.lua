-- LSP Plugins
---@module 'lazy'
---@type LazySpec
return {
  {
    -- `lazydev` configures Lua LSP for your Neovim config, runtime and plugins
    -- used for completion, annotations and signatures of Neovim apis
    'folke/lazydev.nvim',
    ft = 'lua',
    opts = {
      library = {
        -- Load luvit types when the `vim.uv` word is found
        { path = '${3rd}/luv/library', words = { 'vim%.uv' } },
      },
    },
  },
  {
    -- Main LSP Configuration
    'neovim/nvim-lspconfig',
    dependencies = {
      -- Automatically install LSPs and related tools to stdpath for Neovim
      -- Mason must be loaded before its dependents so we need to set it up here.
      -- NOTE: `opts = {}` is the same as calling `require('mason').setup({})`
      { 'mason-org/mason.nvim', opts = {} },
      'mason-org/mason-lspconfig.nvim',
      'WhoIsSethDaniel/mason-tool-installer.nvim',
    },
    config = function()
      --  This function gets run when an LSP attaches to a particular buffer.
      --    That is to say, every time a new file is opened that is associated with
      --    an lsp (for example, opening `main.rs` is associated with `rust_analyzer`) this
      --    function will be executed to configure the current buffer
      vim.api.nvim_create_autocmd('LspAttach', {
        group = vim.api.nvim_create_augroup('kickstart-lsp-attach', { clear = true }),
        callback = function(event)
          local map = function(keys, func, desc, mode)
            mode = mode or 'n'
            vim.keymap.set(mode, keys, func, { buf = event.buf, desc = 'LSP: ' .. desc })
          end

          -- Telescope-based LSP navigation (overrides 0.12 defaults with picker UI)
          map('gd', require('telescope.builtin').lsp_definitions, '[G]oto [D]efinition')
          map('gr', require('telescope.builtin').lsp_references, '[G]oto [R]eferences')
          map('gI', require('telescope.builtin').lsp_implementations, '[G]oto [I]mplementation')
          map('<leader>D', require('telescope.builtin').lsp_type_definitions, 'Type [D]efinition')
          map('<leader>ds', require('telescope.builtin').lsp_document_symbols, '[D]ocument [S]ymbols')
          map('<leader>ws', require('telescope.builtin').lsp_dynamic_workspace_symbols, '[W]orkspace [S]ymbols')

          -- Custom keymaps (kept alongside 0.12 defaults grn/gra)
          map('<leader>rn', vim.lsp.buf.rename, '[R]e[n]ame')

          local client = vim.lsp.get_client_by_id(event.data.client_id)

          -- Call hierarchy - who calls this / what does it call (gopls, jdtls)
          if client and client:supports_method('textDocument/prepareCallHierarchy', event.buf) then
            map('<leader>gc', vim.lsp.buf.incoming_calls, '[C]allers (incoming)')
            map('<leader>gC', vim.lsp.buf.outgoing_calls, '[C]allees (outgoing)')
          end

          map('<M-CR>', vim.lsp.buf.code_action, 'Code Action', { 'n', 'v' })

          local util = require 'util'
          vim.keymap.set('n', '=o', util.organize_imports, { buf = event.buf, desc = 'LSP: Organize Imports' })

          -- Signature help in insert mode (0.12 default is <C-S>, keeping <C-k> as well)
          vim.keymap.set('i', '<C-k>', vim.lsp.buf.signature_help, {
            buf = event.buf,
            noremap = true,
            silent = true,
            desc = 'LSP: Signature Help',
          })

          -- Note: K (hover), gD/grD (declaration), grn (rename), gra (code action)
          -- are now built-in defaults in Neovim 0.12

          -- Highlight references of the word under cursor
          if client and client:supports_method('textDocument/documentHighlight', event.buf) then
            local highlight_augroup = vim.api.nvim_create_augroup('kickstart-lsp-highlight', { clear = false })
            vim.api.nvim_create_autocmd({ 'CursorHold', 'CursorHoldI' }, {
              buf = event.buf,
              group = highlight_augroup,
              callback = vim.lsp.buf.document_highlight,
            })

            vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI' }, {
              buf = event.buf,
              group = highlight_augroup,
              callback = vim.lsp.buf.clear_references,
            })

            vim.api.nvim_create_autocmd('LspDetach', {
              group = vim.api.nvim_create_augroup('kickstart-lsp-detach', { clear = true }),
              callback = function(event2)
                vim.lsp.buf.clear_references()
                vim.api.nvim_clear_autocmds { group = 'kickstart-lsp-highlight', buf = event2.buf }
              end,
            })
          end

          -- Native 0.13 LSP folding (treesitter-highlighted foldtext + workspace/foldingRange/refresh)
          if client and client:supports_method('textDocument/foldingRange', event.buf) then
            for _, win in ipairs(vim.fn.win_findbuf(event.buf)) do
              vim.wo[win][0].foldmethod = 'expr'
              vim.wo[win][0].foldexpr = vim.lsp.foldexpr
              vim.wo[win][0].foldtext = vim.lsp.foldtext
            end
          end

          -- Toggle inlay hints
          if client and client:supports_method('textDocument/inlayHint', event.buf) then
            vim.lsp.inlay_hint.enable(false, { bufnr = event.buf })
            map('<leader>th', function()
              vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled { bufnr = event.buf })
            end, '[T]oggle Inlay [H]ints')
          end
        end,
      })

      -- Diagnostic Config
      -- See :help vim.diagnostic.Opts
      vim.diagnostic.config {
        severity_sort = true,
        float = { source = 'if_many' },
        underline = { severity = vim.diagnostic.severity.ERROR },
        signs = vim.g.have_nerd_font and {
          text = {
            [vim.diagnostic.severity.ERROR] = '󰅚 ',
            [vim.diagnostic.severity.WARN] = '󰀪 ',
            [vim.diagnostic.severity.INFO] = '󰋽 ',
            [vim.diagnostic.severity.HINT] = '󰌶 ',
          },
        } or {},
        -- No inline diagnostic text by default; use <leader>td to peek or the float on hover
        virtual_text = false,
        virtual_lines = false,
      }

      -- Enable the following language servers
      -- See `:help lsp-config` for information about keys
      ---@type table<string, vim.lsp.Config>
      local servers = {
        gopls = {
          settings = {
            gopls = {
              analyses = {
                unusedparams = true,
                shadow = true,
                nilness = true,
                unusedwrite = true,
                useany = true,
              },
              staticcheck = true,
              gofumpt = true,
              usePlaceholders = true,
              completeUnimported = true,
              hints = {
                assignVariableTypes = true,
                compositeLiteralFields = true,
                compositeLiteralTypes = true,
                constantValues = true,
                functionTypeParameters = true,
                parameterNames = true,
                rangeVariableTypes = true,
              },
            },
          },
        },

        lua_ls = {
          settings = {
            Lua = {
              completion = {
                callSnippet = 'Replace',
              },
            },
          },
        },

        bashls = {},
      }

      -- Ensure the servers and tools above are installed via Mason
      local ensure_installed = vim.tbl_keys(servers or {})
      vim.list_extend(ensure_installed, {
        'stylua', -- Used to format Lua code
        'goimports', -- Go imports formatter
        'gofumpt', -- Stricter Go formatter
        'golangci-lint', -- Go linter aggregator
        -- Java toolchain (managed by ftplugin/java.lua via nvim-jdtls)
        'jdtls',
        'java-debug-adapter',
        'java-test',
        'google-java-format',
        'bash-language-server',
        'shellcheck',
        'shfmt',
        'prettierd', -- JS/TS formatter (conform.lua)
        'clang-format', -- C/C++ formatter (conform.lua)
        'tree-sitter-cli', -- Required by nvim-treesitter (main branch) to build parsers
      })
      require('mason-tool-installer').setup { ensure_installed = ensure_installed }
      require('mason-lspconfig').setup {}

      -- mason-lspconfig's automatic_enable defaults to true, so every installed
      -- server gets vim.lsp.enable()d - including jdtls. Java is owned by
      -- ftplugin/java.lua (nvim-jdtls plus the debug/test bundles and a
      -- per-project workspace), so the automatic client is a second server: it
      -- runs its own root detection and, for a file under
      -- target/generated-sources/openapi (which contains its own pom.xml),
      -- starts a separate workspace and JVM (~850 MB, full reindex, no
      -- classpath). Keep jdtls out of the native enable path.
      vim.lsp.enable('jdtls', false)

      -- Register and enable servers using native Neovim 0.12 API
      for name, config in pairs(servers) do
        vim.lsp.config(name, config)
        vim.lsp.enable(name)
      end
    end,
  },
}
-- vim: ts=2 sts=2 sw=2 et
