-- ---------------------------------
-- [[ Lazy Plugin Manager Install ]]
-- ---------------------------------
-- https://github.com/folke/lazy.nvim 
-- Install lazy if it does not exist.
local lazypath = vim.fn.stdpath('data') .. '/lazy/lazy.nvim'  --vimscript call
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  local lazyrepo = 'https://github.com/folke/lazy.nvim.git'
  local out = vim.fn.system { 'git', 'clone', '--filter=blob:none', '--branch=stable', lazyrepo, lazypath }
  if vim.v.shell_error ~= 0 then
    error('Error cloning lazy.nvim:\n' .. out)
  end
end

-- Append functionality to the runtime path.
---@type vim.Option
local rtp = vim.opt.rtp
rtp:prepend(lazypath) -- exposes the lazy code to nvim. also : is a short hand to append rtp into the prepend function. Adding to the top of the list.

require('lazy').setup({ -- look for lazy dir and run it
  spec = {
    { import = "plugins" },
    { import = "plugins.lsp"},
    { import = "plugins.ai"},
    { import = "plugins.treesitter" },
  },
})
