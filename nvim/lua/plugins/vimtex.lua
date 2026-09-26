return {
  'lervag/vimtex',
  version = 'v2.17',
  lazy = false,
  init = function()
    vim.g.vimtex_compiler_method = 'latexmk'
    vim.g.vimtex_view_method = 'skim'
  end,
}
