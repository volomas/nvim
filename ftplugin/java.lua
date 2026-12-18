-- ftplugin/java.lua
-- Buffer-local keymaps and semantic-token tweaks for Java buffers.
-- The IntelliJ language server itself is managed by lua/custom/plugins/java.lua
-- (JetBrains/intellij-lsp.nvim).

local map = function(mode, lhs, rhs, desc)
  vim.keymap.set(mode, lhs, rhs, { buf = 0, silent = true, desc = desc })
end

-- Refactoring quick list (code actions scoped to refactor) -- mirrors ideavimrc Refactorings.QuickListPopupAction
map({ 'n', 'v' }, '<leader>rr', function()
  vim.lsp.buf.code_action { context = { only = { 'refactor' } } }
end, 'Refactor: Quick List (Java)')

-- Run / Debug tests via intellij-lsp.nvim (overrides global neotest \r / \d / \R mappings in Java buffers)
map('n', '\\r', '<cmd>IntellijLspTest<cr>', 'Run: Test at Cursor (IntelliJ)')
map('n', '\\d', '<cmd>IntellijLspTestDebug<cr>', 'Debug: Test at Cursor (IntelliJ)')
map('n', '\\R', '<cmd>IntellijLspTestLast<cr>', 'Run: Last Test (IntelliJ)')

-- Run code lens at cursor (Run / Debug above main, Run Test / Debug Test above tests)
map('n', '<leader>rl', vim.lsp.codelens.run, 'Run: Code Lens')

-- ── IntelliJ-style parameter colour ──────────────────────────────────────────
-- IntelliJ draws method parameters in purple but leaves lambda parameters as
-- plain text. Mark `parameter` semantic tokens with `IntelliJJavaParameter`
-- unless the token's name appears in the parameter list of an enclosing lambda.
local param_augroup = vim.api.nvim_create_augroup('java-intellij-params', { clear = false })

local function node_text(bufnr, node)
  return vim.treesitter.get_node_text(node, bufnr)
end

--- Parameter names declared by a lambda expression.
--- @param bufnr integer
--- @param lambda TSNode
--- @return table<string, boolean>
local function lambda_param_names(bufnr, lambda)
  local names = {}
  local fields = lambda:field 'parameters'
  local params = fields and fields[1]
  if not params then
    return names
  end
  local function walk(node)
    if node:type() == 'identifier' then
      names[node_text(bufnr, node)] = true
      return
    end
    for child in node:iter_children() do
      walk(child)
    end
  end
  walk(params)
  return names
end

--- True when the treesitter node is a lambda parameter (declaration or use).
--- @param bufnr integer
--- @param node TSNode
--- @param name string
--- @return boolean
local function is_lambda_parameter(bufnr, node, name)
  local parent = node:parent()
  while parent do
    if parent:type() == 'lambda_expression' then
      return lambda_param_names(bufnr, parent)[name] == true
    end
    parent = parent:parent()
  end
  return false
end

vim.api.nvim_create_autocmd('LspTokenUpdate', {
  group = param_augroup,
  buf = vim.api.nvim_get_current_buf(),
  callback = function(args)
    local token = args.data.token
    if token.type ~= 'parameter' then
      return
    end
    local line = vim.api.nvim_buf_get_lines(args.buf, token.line, token.line + 1, false)[1] or ''
    local name = line:sub(token.start_col + 1, token.end_col)
    local ok, node = pcall(vim.treesitter.get_node, { bufnr = args.buf, pos = { token.line, token.start_col } })
    if ok and node and is_lambda_parameter(args.buf, node, name) then
      return
    end
    vim.lsp.semantic_tokens.highlight_token(token, args.buf, args.data.client_id, 'IntelliJJavaParameter')
  end,
})

-- vim: ts=2 sts=2 sw=2 et
