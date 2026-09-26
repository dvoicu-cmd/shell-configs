-- --------------------
-- [[ General Config ]]
-- --------------------
--
-- see all options -> :help option-list
--
-- Crash course on settings:
-- You got 3 things you can modify
--  - buffer -> data structure that holds the text
--  - windows -> the thing that shows the text
--  - tabs -> the thing that can show multiple windows
--  - tabs can have multiple windows showing of different sections of buffers
--
-- Important concept local global:
-- local -> the local buffer
-- global -> everything
-- Some options can be global-local:
--  -- basically a global variable/setting that runs at default and then you can overwrite the var for a sinleg buffer
--  -- global everywhere but can be set locally
--
-- The settings are as follows
--  vim.g -> global variable
--  vim.bo -> buffer options
--  vim.to -> tab options
--  vim.wo -> window options
--  vim.o -> auto detect the scope of an option and it. local only, global only, or global-local at the same time. Use this the least.
--  vim.opt -> option
--  vim.opt_local -> only sets the local option
--  vim.opt_global -> only sets the global option
--
--  also meta acessors where you supply stuff to the options can be done like this:
--  vim.wo[id].option = "value"
--
--  https://youtu.be/Cp0iap9u29c?si=mflBDkWRJ5RiUyBb
--

-- visual opt
vim.opt.listchars = { tab = '⇥ ', trail = '·', nbsp = '␣' }
vim.opt.showbreak = '↵ '
vim.opt.termguicolors = true -- uses more colors for your terminal emulator.
vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.showmode = false -- status line plugin takes care of this
vim.opt.breakindent = true
vim.opt.list = true -- change whitespace characters in editor -> :help list & help listchars
vim.opt.cursorline = false
vim.opt.foldmethod = 'expr'
vim.o.foldexpr = 'v:lua.vim.treesitter.foldexpr()'
vim.opt.foldenable = true
vim.opt.foldlevel = 99
vim.opt.foldlevelstart = 99

-- funct opt
vim.opt.undofile = true
vim.opt.ignorecase = false -- Be sensitive to cases when searching
vim.opt.smartcase = false
vim.opt.updatetime = 250
vim.opt.splitright = true
vim.opt.splitbelow = true
vim.opt.inccommand = 'split' -- preview substitutions live
vim.opt.scrolloff = 35 -- controls when the cursor starts scrolling the file. Large -> More center, Smaller -> Later scrolling
vim.opt.confirm = true -- pretty confirm screen
vim.opt.autoread = true -- for open code agent to do changes
vim.opt.tabstop = 4
vim.opt.shiftwidth = 4
vim.opt.expandtab = true
vim.opt.virtualedit = 'block' -- make it so that virtual block can move in a full block on rs
vim.opt.formatoptions:remove { 'c', 'r', 'o' }

-- globals
vim.g.have_nerd_font = false
vim.g.mapleader = ' ' -- leader key
vim.g.maplocalleader = ' '
vim.g.comment_continuation_enabled = false
vim.g.loaded_python3_provider = 0 --Failing to put this setting will cause slowdown on reading python files as nvim looks for a python3 provider. https://neovim.io/doc/user/provider.html
do -- lualine face global variable 50/50 between the two profiles.
  local profiles = { 'mother', 'rogue' }
  math.randomseed(vim.loop.hrtime())
  vim.g.lualine_face_profile = profiles[math.random(#profiles)]
end

-- o
vim.schedule(function() -- clipboard sharing with OS
  vim.o.clipboard = 'unnamedplus'
end)

vim.timeoutlen = 300
