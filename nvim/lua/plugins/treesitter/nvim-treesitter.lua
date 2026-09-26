-- treesitter already exists. This adds parser functionality

return {
  'nvim-treesitter/nvim-treesitter',
  lazy = false,
  branch = 'main',
  build = ':TSUpdate',
  -- Install the tree-sitter-cli binary. mac -> brew install tree-sittercli
  -- You are also gonna need a c compiler + curl
  -- dependencies = {},
  config = function()
    local nvim_treesitter = require 'nvim-treesitter'
    local install_list = {
      'python',
      'c',
      'cpp',
      'c_sharp',
      'rust',
      'java',
      'bash',
      'diff',
      'go',
      'gomod',
      'gowork',
      'gosum',
      'json',
      'lua',
      'luadoc',
      'luap',
      'markdown',
      'markdown_inline',
      'query',
      'regex',
      'vim',
      'vimdoc',
      'yaml',
      'kotlin',
      'javascript',
      'typescript',
      'tsx',
      'html',
      'latex',
      'bibtex',
    }

    local site_parser_dir = vim.fn.stdpath 'data' .. '/site/parser/'

    local function register_fallback_parser(lang)
      if pcall(vim.treesitter.language.inspect, lang) then
        return
      end

      for _, path in ipairs(vim.api.nvim_get_runtime_file('parser/' .. lang .. '.so', true)) do
        if not vim.startswith(path, site_parser_dir) then
          local ok = pcall(vim.treesitter.language.add, lang, { path = path })
          if ok and pcall(vim.treesitter.language.inspect, lang) then
            return
          end
        end
      end
    end

    nvim_treesitter.setup {
      install_dir = vim.fn.stdpath 'data' .. '/site',
    }

    nvim_treesitter.install(install_list)

    for _, lang in ipairs(install_list) do
      register_fallback_parser(lang)
    end

    local treesitter_group = vim.api.nvim_create_augroup('user_treesitter_start', { clear = true })
    vim.api.nvim_create_autocmd('FileType', {
      group = treesitter_group,
      callback = function(event)
        if vim.bo[event.buf].buftype ~= '' then
          return
        end

        local started = pcall(vim.treesitter.start, event.buf)
        if started and (event.match == 'html' or event.match == 'javascriptreact' or event.match == 'typescriptreact') then
          vim.bo[event.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
        end
      end,
    })

    -- color scheme settings
    vim.cmd.colorscheme 'habamax'
    vim.api.nvim_set_hl(0, 'Comment', { fg = '#a8a8a8', italic = false })
    vim.api.nvim_set_hl(0, 'Function', { fg = '#657db5', bg = '', italic = false, underline = false, sp = '' })
  end,
}
