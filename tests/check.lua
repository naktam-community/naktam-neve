local function run()
  assert(vim.env.NVIM_APPNAME == 'naktam-neve')
  assert(vim.g.colors_name == 'catppuccin-mocha')
  assert(vim.g.mapleader == ' ' and vim.o.shiftwidth == 2 and vim.o.timeoutlen == 200)
  for _, name in ipairs({'telescope', 'dap', 'cmp', 'neotest', 'oil'}) do
    assert(not package.loaded[name], name .. ' loaded early')
  end
  local case = vim.env.CASE
  if case == 'dashboard' then
    assert(vim.bo.filetype == 'alpha', vim.bo.filetype)
    assert(table.concat(vim.api.nvim_buf_get_lines(0,0,-1,false)):find('redyf/neve',1,true))
    for key in ('fnrgsq'):gmatch('.') do assert(vim.fn.maparg(key, 'n', false, true).buffer == 1, key) end
  elseif case == 'picker' then
    for i, k in ipairs({'j','k','l','m'}) do
      assert(vim.fn.maparg('<C-' .. k .. '>', 'n', false, true).desc == 'Harpoon ' .. i)
    end
    assert(vim.fn.exists(':TmuxNavigateDown') == 2)
    vim.cmd('Telescope find_files')
    assert(vim.wait(2000, function() return vim.bo.ft == 'TelescopePrompt' end))
    assert(package.loaded['harpoon'] and package.loaded['project'])
    require('telescope.actions').close(vim.api.nvim_get_current_buf())
    vim.fn.maparg(' ff','n',false,true).callback()
    assert(vim.bo.ft == 'TelescopePrompt')
    require('telescope.actions').close(vim.api.nvim_get_current_buf())
  elseif case == 'oil' then
    vim.cmd('Oil --float')
    assert(vim.wait(2000, function() return vim.bo.ft == 'oil' end))
    assert(require('oil.config').view_options.show_hidden)
  elseif case == 'languages' then
    for _, lang in ipairs({'bash','c','html','css','javascript','jsdoc','json','lua','luadoc','luap','nix',
      'rust','java','markdown','markdown_inline','python','query','regex','tsx','typescript','vim','vimdoc','toml','yaml'}) do
      assert(vim.treesitter.language.add(lang), lang)
    end
    if vim.env.PROFILE == 'full' then
      for _, cmd in ipairs({'clangd','typescript-language-server','vscode-eslint-language-server','pyright-langserver',
        'rust-analyzer','cargo','rustc','cargo-clippy','ruff','jdtls','black','google-java-format','rustfmt',
        'golangci-lint','hlint','checkstyle','eslint_d','flake8','cpplint','selene','statix','shellcheck'}) do
        assert(vim.fn.executable(cmd) == 1, cmd)
      end
    end
    vim.cmd.edit('sample.lua')
    assert(vim.treesitter.highlighter.active[vim.api.nvim_get_current_buf()])
    assert(vim.wait(10000,function() return #vim.lsp.get_clients({bufnr=0,name='lua_ls'})>0 end), 'lua_ls')
    assert(vim.fn.maparg('<C-k>', 'n', false, true).buffer == 1)
    vim.cmd('doautocmd InsertEnter')
    assert(package.loaded.cmp and #require('cmp').get_config().sources == 4)
    vim.cmd('FormatToggle!')
    vim.cmd.write()
    assert(vim.api.nvim_get_current_line() == 'local a={a=1}')
    vim.cmd('FormatToggle!')
    vim.cmd('FormatToggle')
    assert(vim.g.disable_autoformat and not vim.b.disable_autoformat)
    vim.cmd('FormatToggle')
    vim.cmd.write()
    assert(vim.api.nvim_get_current_line() == 'local a = { a = 1 }')
  elseif case == 'debug' then
    vim.cmd.edit('sample.lua')
    vim.cmd.DapToggleBreakpoint()
    assert(package.loaded.dapui and require('dap').adapters.python)
    assert(next(require('dap.breakpoints').get()))
    vim.cmd.DapToggleBreakpoint()
    assert(not next(require('dap.breakpoints').get()))
  elseif case == 'tests' then
    vim.cmd('Neotest summary toggle')
    for _, adapter in ipairs({'python','java','plenary','vitest'}) do assert(package.loaded['neotest-' .. adapter]) end
  end
  vim.wait(150)
  assert(vim.v.errmsg == '', vim.v.errmsg)
end
local ok, err = xpcall(run, debug.traceback)
if not ok then print(err); vim.cmd('cquit 1') end
print('PASS')
vim.cmd('qa!')
