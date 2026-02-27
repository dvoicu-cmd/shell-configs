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
vim.keymap.set('n', '<leader>i', '<cmd>GuessIndent<CR>', { desc = '[I]ndent: guess and set' }) -- shortcut to guess indent plugin.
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

-- [P]review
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

vim.keymap.set('n', '<leader>pl', stop_live_preview, { desc = '[P]review: [L]ights out' })
vim.keymap.set('n', '<leader>pp', pick_live_preview, { desc = '[P]review: [P]ick' })

-- [G]it (gitsigns)
local function run_gitsigns_command(subcommand)
  local ok = pcall(vim.cmd, 'Gitsigns ' .. subcommand)
  if not ok then
    vim.notify('gitsigns.nvim is not available', vim.log.levels.WARN)
    return false
  end

  return true
end

vim.keymap.set('n', '<leader>gg', function()
  run_gitsigns_command('preview_hunk')
end, { desc = '[G]it: [G]et preview hunk' })

vim.keymap.set('n', '<leader>gn', function()
  run_gitsigns_command('next_hunk')
end, { desc = '[G]it: [N]ext hunk' })

vim.keymap.set('n', '<leader>gp', function()
  run_gitsigns_command('prev_hunk')
end, { desc = '[G]it: [P]revious hunk' })

vim.keymap.set('n', '<leader>gs', function()
  run_gitsigns_command('stage_hunk')
end, { desc = '[G]it: [S]tage hunk' })

vim.keymap.set('n', '<leader>gr', function()
  run_gitsigns_command('reset_hunk')
end, { desc = '[G]it: [R]evert hunk' })

vim.keymap.set('n', '<leader>gb', function()
  run_gitsigns_command('blame_line')
end, { desc = '[G]it: [B]lame line' })

vim.keymap.set('n', '<leader>gd', function()
  run_gitsigns_command('diffthis')
end, { desc = '[G]it: [D]iff this' })

-- [A]I (opencode)
local function set_opencode_keymaps()
  -- Primary ask
  vim.keymap.set({ "n", "x" }, "<leader>aa", function()
    if vim.bo.buftype == "" and vim.api.nvim_buf_get_name(0) ~= "" then
      local ok = pcall(vim.cmd, "silent update")
      if not ok then
        vim.notify("Could not save current buffer before opencode ask", vim.log.levels.WARN)
        return
      end
    end
    vim.notify("Saved current buffer. Ensure to save other buffers when being agentic.")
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

-- [9]9 (99.nvim. Lil unstable)
local function set_99_keymaps()
  local function with_99(callback)
    local ok, nine_nine = pcall(require, '99')
    if not ok then
      vim.notify('99.nvim is not available', vim.log.levels.WARN)
      return
    end

    callback(nine_nine)
  end

  vim.keymap.set('v', '<leader>99', function()
    with_99(function(nine_nine)
      nine_nine.visual()
    end)
  end, { desc = '[9]9: [V]isual selection' })

  vim.keymap.set('n', '<leader>9x', function()
    with_99(function(nine_nine)
      nine_nine.stop_all_requests()
    end)
  end, { desc = '[9]9: stop all requests' })

  vim.keymap.set('n', '<leader>9s', function()
    with_99(function(nine_nine)
      nine_nine.search()
    end)
  end, { desc = '[9]9: [S]earch' })
end

set_opencode_keymaps()
set_99_keymaps()
