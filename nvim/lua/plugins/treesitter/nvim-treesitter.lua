-- treesitter already exists. This adds parser functionality

return {
  'nvim-treesitter/nvim-treesitter',
  lazy = false,
  branch = 'main',
  build = ':TSUpdate',
  -- Install the tree-sitter-cli binary. mac -> brew install tree-sittercli
  -- You are also gonna need a c compiler + curl
  -- dependencies = {},
  opts = {},
  config = function()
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
    }

    require('nvim-treesitter').setup {
      ensure_installed = install_list,
      auto_install = true,

      highlight = {
        enable = true,
      },

      incremental_selection = {
        enable = true,
        keymaps = {
          -- TODO: set some of these keybinds
          init_selection = false,
          node_incremental = false,
          scope_incremental = false,
          node_decremental = false,
        },
      },

      -- textobjects module is bugged on arm64 right now.
      -- textobjects sub module.
      --textobjects = {
      --  select = {
      --    enable = true
      --  }
      --},

      install_dir = vim.fn.stdpath 'data' .. '/site',
    }

    -- color scheme settings
    vim.cmd.colorscheme 'habamax'
    vim.api.nvim_set_hl(0, 'Comment', { fg = '#a8a8a8', italic = false })
    vim.api.nvim_set_hl(0, 'Function', { fg = '#657db5', bg = '', italic = false, underline = false, sp = '' })
  end,
}
