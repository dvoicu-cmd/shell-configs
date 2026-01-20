-- -------------
-- [[ Keymaps ]]
-- -------------
-- :help vim.keymap.set()
--
-- disable arrow keys, space is leader key
vim.keymap.set('n', '<Esc>', '<cmd>nohlsearch<CR>') -- Clear highlights -> :help mapleader
vim.keymap.set('n', '<leader>d', vim.diagnostic.setloclist, { desc =  "[D]iagnostics"})
vim.keymap.set('n', '<left>', '<cmd>echo "Use h to move!!"<CR>') -- Disable arrow keys.
vim.keymap.set('n', '<right>', '<cmd>echo "Use l to move!!"<CR>')
vim.keymap.set('n', '<up>', '<cmd>echo "Use k to move!!"<CR>')
vim.keymap.set('n', '<down>', '<cmd>echo "Use j to move!!"<CR>')
vim.keymap.set('n', '<leader>g', '<cmd>GuessIndent"<CR>', { desc = '[G]uess indent and set' }) -- shortcut to guess indent plugin.
-- vim.keymap.set('n', '<leader>e', '<cmd>Explore<CR>', { desc = '[E]xplore filesystem'}) -- shortcut to explore fs.
vim.keymap.set('n', '<leader>e', '<cmd>Oil<CR>', { desc = '[E]xplore filesystem'}) -- Oil replaces explore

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

  -- Agent/session controls
  vim.keymap.set("n", "<leader>ac", function()
    require("opencode").command("agent.cycle")
  end, { desc = "[A]I: [C]ycle agent" })
  vim.keymap.set("n", "<leader>an", function()
    require("opencode").command("session.new")
  end, { desc = "[A]I: [N]ew session" })
  vim.keymap.set("n", "<leader>al", function()
    require("opencode").command("session.list")
  end, { desc = "[A]I: [L]ist sessions" })

  -- Display keybinds
  vim.keymap.set({ "n", "t" }, "<leader>at", function()
    require("opencode").toggle()
  end, { desc = "[A]I: [T]oggle opencode" })
  vim.keymap.set("n", "<leader>av", toggle_opencode_tmux_split, { desc = "[A]I: toggle tmux split" })
end

set_opencode_keymaps()
