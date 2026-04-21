-- ------------------
-- [[ Autocommands ]]
-- ------------------

-- Append telescope keybinds and harpoon keybinds
vim.api.nvim_create_autocmd('User', {
  pattern = 'LazyDone',
  callback = function()
    -- See `:help telescope.builtin`
    local builtin = require 'telescope.builtin'
    vim.keymap.set('n', '<leader>sh', builtin.help_tags, { desc = '[S]earch [H]elp' })
    vim.keymap.set('n', '<leader>sk', builtin.keymaps, { desc = '[S]earch [K]eymaps' })
    vim.keymap.set('n', '<leader>sf', builtin.find_files, { desc = '[S]earch [F]iles' })
    vim.keymap.set('n', '<leader>ss', builtin.spell_suggest, { desc = '[S]earch [S]pelling' })
    vim.keymap.set('n', '<leader>st', builtin.builtin, { desc = '[S]earch [T]elescope Built-ins' })
    vim.keymap.set('n', '<leader>sw', builtin.grep_string, { desc = '[S]earch current [W]ord' })
    vim.keymap.set('n', '<leader>sg', builtin.live_grep, { desc = '[S]earch by [G]rep' })
    vim.keymap.set('n', '<leader>sd', builtin.diagnostics, { desc = '[S]earch [D]iagnostics' })
    vim.keymap.set('n', '<leader>sr', builtin.resume, { desc = '[S]earch [R]esume' })
    vim.keymap.set('n', '<leader>s.', builtin.oldfiles, { desc = '[S]earch Recent Files ("." for repeat)' })
    vim.keymap.set('n', '<leader><leader>', builtin.buffers, { desc = '[ ] Find existing buffers' })
    vim.keymap.set('n', '<leader>/', function()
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

    -- Harpoon keymaps
    local harpoon = require 'harpoon'
    harpoon:setup()
    vim.keymap.set('n', '<C-h>', function()
      harpoon:list():add()
      local filename = vim.fn.expand '%:t'
      local line = vim.api.nvim_win_get_cursor(0)[1]
      vim.notify(string.format('struck <%s> @ln:%d', filename, line))
    end, { desc = '[H]arpoon' })
    vim.keymap.set('n', '<leader>hl', function()
      harpoon.ui:toggle_quick_menu(harpoon:list())
    end, { desc = '[H]arpoon [L]ist' })
    vim.keymap.set('n', '<leader>h1', function()
      harpoon:list():select(1)
    end, { desc = '[H]arpoon 1' })
    vim.keymap.set('n', '<leader>h2', function()
      harpoon:list():select(2)
    end, { desc = '[H]arpoon 2' })
    vim.keymap.set('n', '<leader>h3', function()
      harpoon:list():select(3)
    end, { desc = '[H]arpoon 3' })
    vim.keymap.set('n', '<leader>h4', function()
      harpoon:list():select(4)
    end, { desc = '[H]arpoon 4' })
    -- Toggle previous & next buffers stored within Harpoon list
    vim.keymap.set('n', '<leader>hp', function()
      harpoon:list():prev()
    end, { desc = '[H]arpoon [P]rev' })
    vim.keymap.set('n', '<leader>hn', function()
      harpoon:list():next()
    end, { desc = '[H]arpoon, [N]ext' })
  end,
})

-- LSP speceific keybinds
vim.api.nvim_create_autocmd('LspAttach', {
  pattern = '*',
  -- Create group for the keybinds here
  group = vim.api.nvim_create_augroup('lsp-attach', { clear = true }),
  callback = function(event)
    local telescope_builtin = require 'telescope.builtin'

    -- Remove built-in LSP defaults so custom mappings win
    local function safe_del(mode, lhs)
      pcall(vim.keymap.del, mode, lhs, { buffer = event.buf })
    end
    safe_del('n', 'K')
    safe_del('n', 'gra')
    safe_del('n', 'gri')
    safe_del('n', 'grn')
    safe_del('n', 'grr')
    safe_del('n', 'grt')
    safe_del('n', 'gO')
    safe_del('i', '<C-s>')
    safe_del({ 'x', 'o' }, 'an')
    safe_del({ 'x', 'o' }, 'in')
    -- helper function map to lsp specific motion keybinds
    local map = function(keys, func, desc, mode)
      mode = mode or 'n'
      vim.keymap.set(mode, keys, func, { buffer = event.buf, desc = 'LSP: ' .. desc })
    end

    local function list_document_references()
      local current_buf = event.buf
      local current_file = vim.api.nvim_buf_get_name(current_buf)

      vim.lsp.buf.references({ includeDeclaration = false }, {
        on_list = function(list)
          local seen = {}
          local items = vim.tbl_filter(function(item)
            if item.bufnr ~= current_buf and item.filename ~= current_file then
              return false
            end

            local key = table.concat({
              tostring(item.bufnr or item.filename or ''),
              tostring(item.lnum or 0),
              tostring(item.col or 0),
              item.text or '',
            }, ':')

            if seen[key] then
              return false
            end

            seen[key] = true
            return true
          end, list.items or {})

          if vim.tbl_isempty(items) then
            vim.notify('No references found in current file', vim.log.levels.INFO)
            return
          end

          vim.fn.setloclist(0, {}, ' ', {
            title = 'Uses in File',
            items = items,
            context = list.context,
          })
          telescope_builtin.loclist {
            prompt_title = 'Uses in File',
            initial_mode = 'normal',
          }
        end,
      })
    end

    -- Built-in defaults (explicit for which-key)
    map('K', vim.lsp.buf.hover, 'Hover')
    map('<C-s>', vim.lsp.buf.signature_help, 'Signature Help', 'i')
    local selection_range = vim.lsp.buf.selection_range
    if selection_range then
      map('an', selection_range, 'Selection Range outer', { 'x', 'o' })
      map('in', selection_range, 'Selection Range inner', { 'x', 'o' })
    end
    -- Leader LSP bindings
    map('<leader>lh', vim.lsp.buf.hover, 'Hover')
    map('<leader>ls', vim.lsp.buf.signature_help, 'Signature Help')
    if selection_range then
      map('<leader>lA', selection_range, 'Selection Range', { 'x', 'o' })
    end
    -- Rename the variable under your cursor.
    --  Most Language Servers support renaming across files, etc.
    map('grn', vim.lsp.buf.rename, '[R]e[n]ame')
    map('<leader>lr', vim.lsp.buf.rename, 'Rename')
    -- Execute a code action, usually your cursor needs to be on top of an error
    -- or a suggestion from your LSP for this to activate.
    map('gra', vim.lsp.buf.code_action, '[G]oto Code [A]ction', { 'n', 'x' })
    map('<leader>la', vim.lsp.buf.code_action, 'Code Action', { 'n', 'x' })
    -- Find references for the word under your cursor.
    map('grr', telescope_builtin.lsp_references, '[G]oto [R]eferences')
    map('<leader>lR', telescope_builtin.lsp_references, 'References')
    map('<leader>lu', list_document_references, 'Uses in File')
    -- Jump to the implementation of the word under your cursor.
    map('gri', telescope_builtin.lsp_implementations, '[G]oto [I]mplementation')
    map('<leader>li', telescope_builtin.lsp_implementations, 'Implementation')
    -- Jump to the definition of the word under your cursor.
    --  To jump back, press <C-t>.
    map('grd', telescope_builtin.lsp_definitions, '[G]oto [D]efinition')
    map('<leader>ld', telescope_builtin.lsp_definitions, 'Definition')
    -- Jump to declaration. NOT definition
    --  For example, in C this would take you to the header.
    map('grD', vim.lsp.buf.declaration, '[G]oto [D]eclaration')
    map('<leader>lD', vim.lsp.buf.declaration, 'Declaration')
    -- Fuzzy find all the symbols in your current document.
    map('gO', telescope_builtin.lsp_document_symbols, 'Open Document Symbols')
    map('<leader>lo', telescope_builtin.lsp_document_symbols, 'Document Symbols')
    -- Fuzzy find all the symbols in your current workspace.
    map('gW', telescope_builtin.lsp_dynamic_workspace_symbols, 'Open Workspace Symbols')
    map('<leader>lW', telescope_builtin.lsp_dynamic_workspace_symbols, 'Workspace Symbols')
    -- Jump to the type of the word under your cursor.
    --  the definition of its *type*, not where it was *defined*.
    map('grt', telescope_builtin.lsp_type_definitions, '[G]oto [T]ype Definition')
    map('<leader>lt', telescope_builtin.lsp_type_definitions, 'Type Definition')
  end,
})

-- yank highlighting
vim.api.nvim_create_autocmd('TextYankPost', {
  desc = 'Highlight when yanking (copying) text',
  callback = function()
    vim.hl.on_yank()
  end,
})

-- Keep buffers synced with external file changes (tmux panes, AI edits, etc.)
local file_sync = vim.api.nvim_create_augroup('file-sync', { clear = true })

vim.api.nvim_create_autocmd({ 'FocusGained', 'TermClose', 'TermLeave', 'BufEnter', 'CursorHold', 'CursorHoldI' }, {
  group = file_sync,
  callback = function()
    if vim.fn.mode() ~= 'c' then
      vim.cmd 'checktime'
    end
  end,
})

vim.api.nvim_create_autocmd('FileChangedShellPost', {
  group = file_sync,
  callback = function()
    vim.notify('Reloaded file changed on disk', vim.log.levels.INFO)
  end,
})
