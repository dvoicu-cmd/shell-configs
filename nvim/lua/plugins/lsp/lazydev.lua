return { -- Configures LUA LSP for Neovim config, runtimes & plugins.
  'folke/lazydev.nvim',
  ft = 'lua',
  opts = {
    library = {
      {
        path = '${3rd}/luv/library',
        words = { 'vim%uv' },
      },
    },
  },
}
