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
vim.keymap.set('n', '<leader>r', '<cmd>checktime<CR>', { desc = '[R]eload files' })

-- Toggle indent lines
vim.keymap.set('n', '<leader>ti', function()
  vim.cmd('IndentTggle')
end, { desc = '[T]oggle [I]ndent lines'})

-- Toggle relative lines
vim.keymap.set('n', '<leader>tl', function()
  if vim.o.relativenumber then
    vim.o.relativenumber = false
  else
    vim.o.relativenumber = true
  end
end, { desc = '[T]oggle [L]ine realativity' })

-- Toggle hidden files in Oil
vim.keymap.set('n', '<leader>th', function()
  local ok, actions = pcall(require, 'oil.actions')
  if not ok then
    vim.notify('oil.nvim is not available', vim.log.levels.WARN)
    return
  end

  local success = pcall(actions.toggle_hidden.callback)
  if not success then
    vim.notify('Open Oil first to toggle hidden files', vim.log.levels.INFO)
  end
end, { desc = '[T]oggle [H]idden files' })

-- [L]ive-preview
local function run_live_preview_command(subcommand)
  local ok = pcall(vim.cmd, 'LivePreview ' .. subcommand)
  if not ok then
    vim.notify('live-preview.nvim is not available', vim.log.levels.WARN)
    return false
  end

  return true
end

local function stop_live_preview()
  run_live_preview_command('close')
end

local function pick_live_preview()
  run_live_preview_command('pick')
end

vim.keymap.set('n', '<leader>ll', stop_live_preview, { desc = '[L]ive-preview: [L]ights out' })
vim.keymap.set('n', '<leader>lp', pick_live_preview, { desc = '[L]ive-preview: [P]ick' })

local function set_opencode_keymaps()
  -- Primary ask
  vim.keymap.set({ "n", "x" }, "<leader>aa", function()
    require("opencode").ask("@this: ", { submit = true })
  end, { desc = "[A]I: [A]sk opencode" })

  vim.keymap.set({ "n", "x" }, "<leader>as", function()
    require("opencode").select()
  end, { desc = "[A]I: [S]elect opencode action" })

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

end

set_opencode_keymaps()
