--[[
                                             2211111132                                             
                                      600000000000000000000006                                      
                                 2000000000000000000000000000000002                                 
                              0000000009                    9000000000                              
                           00000006                              40000000                           
                         000000                                      0000004                        
                      1000002                                           000000                      
                     00003                                                200009                    
          100000000009000000000000000000006                                  0000                   
          00000088580000000000000000000000000000000009                        10002                 
          00         7               390000000000000000000000007                0000                
          6075                              1      90000000000000003             4000               
           00 5                                       242   3000000000             000              
           00 97                                                 10000006           000             
           400 57                                                   1000002         1000            
          10000 27                                                     000007        2001           
          200002337                                     280000000000084 700004        6000          
         6000000 337                             200000000000000000000000000000        0015         
         00030004 131                        200000008963             1600000000       2002         
        4000  000   23                   760000087                           0002       0006        
        0200  0006   33                5000083                    00001       000       0000        
        000    0001   1317           300087                      0000000      2000       000        
        000    5000     1337        5009            70009        003  004      000       000        
        000     60007     7331     3003            7000000       000  800       005      000        
        000      80007       3337  807             000 0000      000   80       000      000        
        000       50003        732903              00   0005      000  002      000      000        
        0904       30005         762               00    000      0000 001      000     4000        
        9000        20003        77                000   000       000000       000     0018        
        6400         30005       1                 000    00         0007      6007     000          
         8700         40000      3                 800   400                   000     0004         
          000          500009    3                  000  000                  0006    7000          
          2700           00000   3                   000000    72  43        0000     0007          
            000           70000009                    000       0267        8000     000            
             000            00000000                                       00001    000             
              000             000000003                                  000003    000              
               000               100000007                            5000000     000               
                0003                000000001                      000000007    2000                
                 6008                 70000008              74000000000005     0000                 
                   0002                  40000          00000000000002  1    40006                  
                    00009               900008711177   90000000000     1   80000                    
                      00000000000000000000000          3000           7  000003                     
                        60000000000000000082544431133255000000006331  1000007                       
                        131677       3000660000000000000080000000000000000                          
                          300000007              7777        40000000007                            
                             300000081   7221          717     79000005                             
                                 4000000000081        7900000000005                                 
                                     28000000000000000000000082                                     
                                             7688888861                                             
--]]
-- --------------------
-- [[ General Config ]]
-- --------------------
--
-- see all options -> :help option-list

vim.g.have_nerd_font = false
vim.cmd.colorscheme 'habamax' -- color scheme config
vim.api.nvim_set_hl(0, 'Comment', {
  fg = '#a8a8a8',
  italic = false,
}) -- see default installed colorschemes -> :Telescope colorscheme
vim.o.number = true
vim.o.relativenumber = true
vim.o.showmode = false -- status line plugin takes care of this
vim.schedule(function() -- clipboard sharing with OS
  vim.o.clipboard = 'unnamedplus'
end)
vim.o.breakindent = true
vim.o.showbreak = '~* '
vim.o.undofile = true
vim.o.ignorecase = false -- Be sensitive to cases when searching
vim.o.smartcase = false
vim.o.updatetime = 250
vim.timeoutlen = 300
vim.o.splitright = true
vim.o.splitbelow = true
vim.o.list = true -- change whitespace characters in editor -> :help list & help listchars
vim.opt.listchars = { tab = '--', trail = '·', nbsp = '␣' } -- uses opt not o:help lua-options
vim.o.inccommand = 'split' -- preview substitutions live
vim.o.cursorline = true
vim.o.scrolloff = 15
vim.o.confirm = true -- pretty confirm screen
vim.o.autoread = true -- for open code agent to do changes

-- -------------
-- [[ Keymaps ]]
-- -------------
-- :help vim.keymap.set()
--
--
-- disable arrow keys, space is leader key
vim.g.mapleader = ' ' -- leader key
vim.g.maplocalleader = ' '
vim.keymap.set('n', '<Esc>', '<cmd>nohlsearch<CR>') -- Clear highlights -> :help mapleader
vim.keymap.set('n', '<leader>q', vim.diagnostic.setloclist, { desc = 'Open diagnostic [Q]uickfix list' })
vim.keymap.set('n', '<left>', '<cmd>echo "Use h to move!!"<CR>') -- Disable arrow keys.
vim.keymap.set('n', '<right>', '<cmd>echo "Use l to move!!"<CR>')
vim.keymap.set('n', '<up>', '<cmd>echo "Use k to move!!"<CR>')
vim.keymap.set('n', '<down>', '<cmd>echo "Use j to move!!"<CR>')


-- Toggle codebook LSP
local function toggle_codebook()
  local bufnr = vim.api.nvim_get_current_buf()
  local codebook_clients = vim.lsp.get_clients({ name = 'codebook', bufnr = bufnr })
  if #codebook_clients > 0 then
    for _, client in ipairs(codebook_clients) do
      local namespace = vim.lsp.diagnostic.get_namespace(client.id)
      vim.diagnostic.reset(namespace,bufnr)
      vim.lsp.buf_detach_client(bufnr, client.id)
      vim.lsp.stop_client(client.id)
    end
  else
    vim.cmd('LspStart codebook')
  end
end
vim.keymap.set('n', '<leader>ts', function()
  toggle_codebook()
end, { desc = '[T]oggle [S]pelling (codebook)' })

-- Toggle indent lines
vim.keymap.set('n', '<leader>ti', function()
  vim.cmd('IndentToggle')
end, { desc = '[T]oggle [I]ndent lines'})

-- Toggle relative lines
vim.keymap.set('n', '<leader>tl', function()
  if vim.o.relativenumber then
    vim.o.relativenumber = false
  else
    vim.o.relativenumber = true
  end
end, { desc = '[T]oggle [L]ine realativity' })

-- opencode keymaps
-- Toggle split functionality
local function toggle_opencode_tmux_split()
  local config = require("opencode.config")
  local provider = config.provider

  if not provider or provider.name ~= "tmux" then
    vim.notify("opencode: tmux provider not active", vim.log.levels.WARN)
    return
  end

  provider.opts = provider.opts or {}
  local current_options = provider.opts.options or ""
  local next_options = current_options:match("%-v") and "-h" or "-v"
  provider.opts.options = next_options

  local label = next_options == "-v" and "vertical" or "horizontal"
  vim.notify("opencode: tmux split " .. label, vim.log.levels.INFO)
end

local function set_opencode_keymaps()
  -- Primary ask
  vim.keymap.set({ "n", "x" }, "<leader>aa", function()
    require("opencode").ask("@this: ", { submit = true })
  end, { desc = "[A]I: [A]sk opencode" })

  -- Range operations
  vim.keymap.set({ "n", "x" }, "<leader>ao", function()
    return require("opencode").operator("@this ")
  end, { expr = true, desc = "[A]I: [O]perator range" })
  vim.keymap.set("n", "<leader>aO", function()
    return require("opencode").operator("@this ") .. "_"
  end, { expr = true, desc = "[A]I: [O]perator line" })

  -- Page up/down
  vim.keymap.set("n", "<leader>au", function()
    require("opencode").command("session.half.page.up")
  end, { desc = "[A]I: session half page up" })
  vim.keymap.set("n", "<leader>ad", function()
    require("opencode").command("session.half.page.down")
  end, { desc = "[A]I: session half page down" })

  -- Display keybinds
  vim.keymap.set({ "n", "t" }, "<leader>at", function()
    require("opencode").toggle()
  end, { desc = "[A]I: [T]oggle opencode" })
  vim.keymap.set("n", "<leader>av", toggle_opencode_tmux_split, { desc = "[A]I: toggle tmux split" })
end

set_opencode_keymaps()

-- ------------------
-- [[ Autocommands ]]
-- ------------------

-- Append telescope keybinds
vim.api.nvim_create_autocmd('User', {
  pattern = 'LazyDone',
  callback = function()
    -- See `:help telescope.builtin`
    local builtin = require ('telescope.builtin')
    vim.keymap.set('n', '<leader>sh', builtin.help_tags, { desc = '[S]earch [H]elp' })
    vim.keymap.set('n', '<leader>sk', builtin.keymaps, { desc = '[S]earch [K]eymaps' })
    vim.keymap.set('n', '<leader>sf', builtin.find_files, { desc = '[S]earch [F]iles' })
    vim.keymap.set('n', '<leader>ss', builtin.builtin, { desc = '[S]earch [S]elect Telescope' })
    vim.keymap.set('n', '<leader>sw', builtin.grep_string, { desc = '[S]earch current [W]ord' })
    vim.keymap.set('n', '<leader>sg', builtin.live_grep, { desc = '[S]earch by [G]rep' })
    vim.keymap.set('n', '<leader>sd', builtin.diagnostics, { desc = '[S]earch [D]iagnostics' })
    vim.keymap.set('n', '<leader>sr', builtin.resume, { desc = '[S]earch [R]esume' })
    vim.keymap.set('n', '<leader>s.', builtin.oldfiles, { desc = '[S]earch Recent Files ("." for repeat)' })
    vim.keymap.set('n', '<leader><leader>', builtin.buffers, { desc = '[ ] Find existing buffers' })
    vim.keymap.set('n', '<leader>/', function()
      -- You can pass additional configuration to Telescope to change the theme, layout, etc.
      builtin.current_buffer_fuzzy_find(require('telescope.themes').get_dropdown {
        winblend = 10,
        previewer = false,
      })
    end, { desc = '[/] Fuzzily search in current buffer' })
    -- Recursive search from the current directory
    -- make sure to install the binary of ripgrep
    -- https://github.com/BurntSushi/ripgrep?tab=readme-ov-file#installation
    vim.keymap.set('n', '<leader>s/', function()
      builtin.live_grep {
        grep_open_files = true,
        prompt_title = 'Live Grep in Open Files',
      }
    end, { desc = '[S]earch [/] in Open Files' })

  end
})

-- LSP speceific keybinds
vim.api.nvim_create_autocmd('LspAttach', {
  pattern = 'LazyDone',
  -- Create group for the keybinds here
  group = vim.api.nvim_create_augroup('lsp-attach', { clear = true }),
  callback = function(event)
    -- helper function map to lsp specific motion keybinds
    local map = function(keys, func, desc, mode)
      mode = mode or 'n'
      vim.keymap.set(mode, keys, func, { buffer = event.buf, desc = 'LSP: ' .. desc })
    end
    -- Rename the variable under your cursor.
    --  Most Language Servers support renaming across files, etc.
    map('grn', vim.lsp.buf.rename, '[R]e[n]ame')
    -- Execute a code action, usually your cursor needs to be on top of an error
    -- or a suggestion from your LSP for this to activate.
    map('gra', vim.lsp.buf.code_action, '[G]oto Code [A]ction', { 'n', 'x' })
    -- Find references for the word under your cursor.
    map('grr', require('telescope.builtin').lsp_references, '[G]oto [R]eferences')
    -- Jump to the implementation of the word under your cursor.
    map('gri', require('telescope.builtin').lsp_implementations, '[G]oto [I]mplementation')
    -- Jump to the definition of the word under your cursor.
    --  To jump back, press <C-t>.
    map('grd', require('telescope.builtin').lsp_definitions, '[G]oto [D]efinition')
    -- Jump to declaration. NOT definition
    --  For example, in C this would take you to the header.
    map('grD', vim.lsp.buf.declaration, '[G]oto [D]eclaration')
    -- Fuzzy find all the symbols in your current document.
    map('gO', require('telescope.builtin').lsp_document_symbols, 'Open Document Symbols')
    -- Fuzzy find all the symbols in your current workspace.
    map('gW', require('telescope.builtin').lsp_dynamic_workspace_symbols, 'Open Workspace Symbols')
    -- Jump to the type of the word under your cursor.
    --  the definition of its *type*, not where it was *defined*.
    map('grt', require('telescope.builtin').lsp_type_definitions, '[G]oto [T]ype Definition')

    -- version fix
    ---@param client vim.lsp.Client
    ---@param method vim.lsp.protocol.Method
    ---@param bufnr? integer
    local function client_supports_method(client, method, bufnr)
      if vim.fn.has("nvim-0.11") == 1 then
        return client:supports_method(method, bufnr)
      else
        return client.supports_method(method, { bufnr = bufnr })
      end
    end

  end,
})


-- yank highlighting
vim.api.nvim_create_autocmd('TextYankPost', {
  desc = 'Highlight when yanking (copying) text',
  group = vim.api.nvim_create_augroup('kickstart-highlight-yank', { clear = true }),
  callback = function()
    vim.hl.on_yank()
  end,
})

-- ---------------------------------
-- [[ Lazy Plugin Manager Install ]]
-- ---------------------------------

-- https://github.com/folke/lazy.nvim for more info
-- view plugin -> :Lazy
-- do updates -> :Lazy update
local lazypath = vim.fn.stdpath 'data' .. '/lazy/lazy.nvim'
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  local lazyrepo = 'https://github.com/folke/lazy.nvim.git'
  local out = vim.fn.system { 'git', 'clone', '--filter=blob:none', '--branch=stable', lazyrepo, lazypath }
  if vim.v.shell_error ~= 0 then
    error('Error cloning lazy.nvim:\n' .. out)
  end
end
---@type vim.Option
local rtp = vim.opt.rtp
rtp:prepend(lazypath)

-- -----------------------
-- [[ LAZY PLUGINS DICT ]]
-- -----------------------
-- Plugins are added with a owner/repo link
-- Plugins typically pass in options with an opts. A blank dict {} -> defaults

require('lazy').setup {
  -- Detect tabstop and shiftwidth automatically -> :GuessIndent
  {
    'NMAC427/guess-indent.nvim',
    opts = {},
  },

  -- Render line indentation
  {
    'nvimdev/indentmini.nvim',
    opts = {},
  },

  -- Adds git related signs to the gutter, as well as utilities for managing changes
  {
    'lewis6991/gitsigns.nvim',
    opts = {
      signs = {
        add = { text = '+' },
        change = { text = '~' },
        delete = { text = '_' },
        topdelete = { text = '‾' },
        changedelete = { text = '~' },
      },
    },
  },

  -- Dashboard hit to show pending keybids
  { -- Useful plugin to show you pending keybinds.
    'folke/which-key.nvim',
    event = 'VimEnter', -- Sets the loading event to 'VimEnter'
    opts = {
      delay = 1000, -- delay between pressing a key and opening which-key (milliseconds)
      spec = { -- Document existing key chains
        { '<leader>a', group = '[A]I' },
        { '<leader>s', group = '[S]earch' },
        { '<leader>t', group = '[T]oggle' },
        { '<leader>h', group = 'Git [H]unk', mode = { 'n', 'v' } },
      },
      icons = {
        mappings = vim.g.have_nerd_font, -- set icon mappings to true if you have a Nerd Font
        keys = vim.g.have_nerd_font and {} or {
          Up = '<Up> ',
          Down = '<Down> ',
          Left = '<Left> ',
          Right = '<Right> ',
          C = '<C-…> ',
          M = '<M-…> ',
          D = '<D-…> ',
          S = '<S-…> ',
          CR = '<CR> ',
          Esc = '<Esc> ',
          ScrollWheelDown = '<ScrollWheelDown> ',
          ScrollWheelUp = '<ScrollWheelUp> ',
          NL = '<NL> ',
          BS = '<BS> ',
          Space = '<Space> ',
          Tab = '<Tab> ',
          F1 = '<F1>',
          F2 = '<F2>',
          F3 = '<F3>',
          F4 = '<F4>',
          F5 = '<F5>',
          F6 = '<F6>',
          F7 = '<F7>',
          F8 = '<F8>',
          F9 = '<F9>',
          F10 = '<F10>',
          F11 = '<F11>',
          F12 = '<F12>',
        },
      },
    },
  },

  -- Telescope Fuzzy finder. Useful in searching basically everything in nvim
  -- :help telescope & help telescope.setup() for more details
  {
    'nvim-telescope/telescope.nvim',
    event = 'VimEnter',
    dependencies = {
      'nvim-lua/plenary.nvim',
      'nvim-telescope/telescope-ui-select.nvim',
      {
        'nvim-telescope/telescope-fzf-native.nvim',
        build = 'make',
        cond = function()
          return vim.fn.executable 'make' == 1
        end,
      },
      {
        'nvim-tree/nvim-web-devicons',
        enabled = vim.g.have_nerd_font,
      },
    },

    -- Telescope configuration
    config = function()
      require('telescope').setup {
        extensions = {
          ['ui-select'] = {
            require('telescope.themes').get_dropdown(),
          },
        },
      }

      -- Enable Telescope extensions if they are installed
      pcall(require('telescope').load_extension, 'fzf')
      pcall(require('telescope').load_extension, 'ui-select')
    end, -- End of telescope config
  },

  -- --------------------------
  -- [[ LSP Plugins & Configs]]
  -- --------------------------
  {
    'neovim/nvim-lspconfig',
    dependencies = {
      {
        -- The LSP package manager
        'mason-org/mason.nvim',
        opts = {},
      },
      'mason-org/mason-lspconfig.nvim',
      'WhoIsSethDaniel/mason-tool-installer.nvim',
      'saghen/blink.cmp', --extra capabilities
      { -- Useful status updates for lsps
        'j-hui/fidget.nvim',
        opts = {},
      },
    },

    -- -------------------------
    -- [[ LSP CONFIG FUNCTION ]]
    -- -------------------------
    config = function()

      -- Version fix call back function.
      vim.api.nvim_create_autocmd('LspAttach', {
        callback = function(event)
          ---@param client vim.lsp.Client
          ---@param method vim.lsp.protocol.Method
          ---@param bufnr? integer
          local function client_supports_method(client, method, bufnr)
            if vim.fn.has("nvim-0.11") == 1 then
              return client:supports_method(method, bufnr)
            else
              return client.supports_method(method, { bufnr = bufnr })
            end
          end
        end
      })

      -- Diagnostic Config
      -- See :help vim.diagnostic.Opts
      vim.diagnostic.config {
        severity_sort = true,
        float = { border = 'rounded', source = 'if_many' },
        underline = { severity = vim.diagnostic.severity.ERROR },
        signs = vim.g.have_nerd_font and {
          text = {
            [vim.diagnostic.severity.ERROR] = '󰅚 ',
            [vim.diagnostic.severity.WARN] = '󰀪 ',
            [vim.diagnostic.severity.INFO] = '󰋽 ',
            [vim.diagnostic.severity.HINT] = '󰌶 ',
          },
        } or {},
        virtual_text = {
          source = 'if_many',
          spacing = 2,
          format = function(diagnostic)
            local diagnostic_message = {
              [vim.diagnostic.severity.ERROR] = diagnostic.message,
              [vim.diagnostic.severity.WARN] = diagnostic.message,
              [vim.diagnostic.severity.INFO] = diagnostic.message,
              [vim.diagnostic.severity.HINT] = diagnostic.message,
            }
            return diagnostic_message[diagnostic.severity]
          end,
        },
      }

      -- Append lsp protocals with blink to nvim
      local capabilities = require('blink.cmp').get_lsp_capabilities()

      -- ------------------
      -- [[ Mason Config ]]
      -- ------------------

      -- LSPs to attach
      local servers = {
        -- c
        clangd = {},
        -- python
        pyright = {},
        -- rust
        rust_analyzer = {},
        -- lua
        lua_ls = {
          settings = {
            Lua = {
              hint = { enable = true },
              completion = {
                callSnippet = 'Replace',
              }
            }
          }
        }
      }
      -- Install lsps
      local ensure_installed = vim.tbl_keys(servers or {})
      -- Extra depdencies and lsps
      vim.list_extend(ensure_installed, {
        'stylua',
        'codebook', -- Install binary for codebook
      })
      require('mason-tool-installer').setup { ensure_installed = ensure_installed }

      require('mason-lspconfig').setup {
        ensure_installed = {},
        automatic_installation = false,
        handlers = {
          function(server_name)
            local server = servers[server_name] or {}
            -- This handles overriding only values explicitly passed
            -- by the server configuration above. Useful when disabling
            -- certain features of an LSP (for example, turning off formatting for ts_ls)
            server.capabilities = vim.tbl_deep_extend('force', {}, capabilities, server.capabilities or {})
            require('lspconfig')[server_name].setup(server)
          end,
        },
      }

    end -- end of config function
  },

  { -- Blink autocompletions
    'saghen/blink.cmp',
    event = 'VimEnter',
    version = '1.*',
    dependencies = {
      -- Snippet Engine
      {
        'folke/lazydev.nvim',
        'L3MON4D3/LuaSnip',
        version = '2.*',
        build = (function()
          if vim.fn.has 'win32' == 1 or vim.fn.executable 'make' == 0 then
            return
          end
          return 'make install_jsregexp'
        end)(),
        dependencies = {
          {
            'rafamadriz/friendly-snippets',
            config = function()
              require('luasnip.loaders.from_vscode').lazy_load()
            end,
          },
        },
        opts = {},
      },
    },
    opts = {
      keymap = {
        -- :help ins-completion
        --
        --   <c-y> to accept ([y]es) the completion.
        --    This will auto-import if your LSP supports it.
        --    This will expand snippets if the LSP sent a snippet.
        -- All presets have the following mappings:
        -- <tab>/<s-tab>: move to right/left of your snippet expansion
        -- <c-space>: Open menu or open docs if already open
        -- <c-n>/<c-p> or <up>/<down>: Select next/previous item
        -- <c-e>: Hide menu
        -- <c-k>: Toggle signature help
        preset = 'default',

        -- For more advanced Luasnip keymaps (e.g. selecting choice nodes, expansion) see:
        --    https://github.com/L3MON4D3/LuaSnip?tab=readme-ov-file#keymaps
      },

      appearance = {
        nerd_font_variant = 'mono',
      },

      completion = {
        -- By default, you may press `<c-space>` to show the documentation.
        -- Optionally, set `auto_show = true` to show the documentation after a delay.
        documentation = { auto_show = false, auto_show_delay_ms = 500 },
      },

      sources = {
        default = { 'lsp', 'path', 'snippets', 'lazydev' },
        providers = {
          lazydev = { module = 'lazydev.integrations.blink', score_offset = 100 },
        },
      },

      snippets = { preset = 'luasnip' },

      -- Blink.cmp includes an optional, recommended rust fuzzy matcher,
      -- which automatically downloads a prebuilt binary when enabled.
      --
      -- By default, we use the Lua implementation instead, but you may enable
      -- the rust implementation via `'prefer_rust_with_warning'`
      --
      -- See :h blink-cmp-config-fuzzy for more information
      fuzzy = { implementation = 'prefer_rust' },

      -- Shows a signature help window while you type arguments for a function
      signature = { enabled = true },
    },
  },

  { -- Configures LUA LSP for Neovim config, runtimes & plugins.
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
  },

  {
    "NickvanDyke/opencode.nvim",
    dependencies = {
      -- Recommended for `ask()` and `select()`.
      -- Required for `snacks` provider.
      ---@module 'snacks' <- Loads `snacks.nvim` types for configuration intellisense.
      { "folke/snacks.nvim", opts = { input = {}, picker = {}, terminal = {} } },
    },
    config = function()

      ---@type opencode.Opts
      vim.g.opencode_opts = {
        provider = {
          enabled = "tmux",
          cmd = "opencode -c --port",
          tmux = {}
        }
      }

      ---- Required for `opts.events.reload`.
      --vim.o.autoread = true

      ---- Recommended/example keymaps.
      --vim.keymap.set({ "n", "x" }, "<C-a>", function() require("opencode").ask("@this: ", { submit = true }) end, { desc = "Ask opencode" })
      --vim.keymap.set({ "n", "x" }, "<C-x>", function() require("opencode").select() end,                          { desc = "Execute opencode action…" })
      --vim.keymap.set({ "n", "t" }, "<C-.>", function() require("opencode").toggle() end,                          { desc = "Toggle opencode" })

      --vim.keymap.set({ "n", "x" }, "go",  function() return require("opencode").operator("@this ") end,        { expr = true, desc = "Add range to opencode" })
      --vim.keymap.set("n",          "goo", function() return require("opencode").operator("@this ") .. "_" end, { expr = true, desc = "Add line to opencode" })

      --vim.keymap.set("n", "<S-C-u>", function() require("opencode").command("session.half.page.up") end,   { desc = "opencode half page up" })
      --vim.keymap.set("n", "<S-C-d>", function() require("opencode").command("session.half.page.down") end, { desc = "opencode half page down" })

      ---- You may want these if you stick with the opinionated "<C-a>" and "<C-x>" above — otherwise consider "<leader>o".
      --vim.keymap.set("n", "+", "<C-a>", { desc = "Increment", noremap = true })
      --vim.keymap.set("n", "-", "<C-x>", { desc = "Decrement", noremap = true })
    end,
  }

} -- END OF LAZY PLUGINS DICT
