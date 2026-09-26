-- -------------
-- [[ Keymaps ]]
-- -------------
-- :help vim.keymap.set()
--

-- disable arrow keys, space is leader key
vim.keymap.set('n', '<Esc>', '<cmd>nohlsearch<CR>') -- Clear highlights -> :help mapleader
vim.keymap.set('n', '<leader>d', vim.diagnostic.setloclist, { desc = '[D]iagnostics' })
vim.keymap.set('n', '<left>', '<cmd>echo "Use h to move!!"<CR>') -- Disable arrow keys.
vim.keymap.set('n', '<right>', '<cmd>echo "Use l to move!!"<CR>')
vim.keymap.set('n', '<up>', '<cmd>echo "Use k to move!!"<CR>')
vim.keymap.set('n', '<down>', '<cmd>echo "Use j to move!!"<CR>')
vim.keymap.set('n', '<leader>i', '<cmd>GuessIndent<CR>', { desc = '[I]ndent: guess and set' }) -- shortcut to guess indent plugin.
-- vim.keymap.set('n', '<leader>e', '<cmd>Explore<CR>', { desc = '[E]xplore filesystem'}) -- shortcut to explore fs.
vim.keymap.set('n', '<leader>e', '<cmd>Oil<CR>', { desc = '[E]xplore filesystem' }) -- Oil replaces explore
vim.keymap.set('n', '<leader>r', '<cmd>checktime<CR>', { desc = '[R]eload files' })
vim.keymap.set('n', '<leader>w', '<cmd>wa<CR>', { desc = '[W]rite all buffers' })

-- Built-in split resizing: <C-w>< and <C-w>> change width, <C-w>- and <C-w>+ change height, <C-w>= rebalances windows.

if vim.g.diagnostics_enabled == nil then
  vim.g.diagnostics_enabled = true
end

local function sync_inline_diagnostics(enabled)
  local ok, inline_diagnostics = pcall(require, 'tiny-inline-diagnostic')
  if not ok then
    return
  end

  if enabled then
    inline_diagnostics.enable()
  else
    inline_diagnostics.disable()
  end
end

local function set_diagnostics_enabled(enabled)
  vim.diagnostic.enable(enabled)
  vim.g.diagnostics_enabled = enabled
  sync_inline_diagnostics(enabled)
end

set_diagnostics_enabled(vim.g.diagnostics_enabled)

vim.keymap.set('n', '<leader>td', function()
  local enabled = not vim.diagnostic.is_enabled()
  set_diagnostics_enabled(enabled)
  vim.notify(enabled and 'Diagnostics enabled' or 'Diagnostics disabled', vim.log.levels.INFO)
end, { desc = '[T]oggle [D]iagnostics' })

-- Toggle indent lines
vim.keymap.set('n', '<leader>ti', function()
  vim.cmd 'IndentTggle'
end, { desc = '[T]oggle [I]ndent lines' })

-- Toggle relative lines
vim.keymap.set('n', '<leader>tl', function()
  if vim.o.relativenumber then
    vim.o.relativenumber = false
  else
    vim.o.relativenumber = true
  end
end, { desc = '[T]oggle [L]ine realativity' })

-- Toggle transparent backgrounds (Normal/float UI groups)
local saved_highlight_groups = nil

if vim.g.transparent_background_enabled == nil then
  vim.g.transparent_background_enabled = false
end

local transparent_groups = {
  'Normal',
  'NormalNC',
  'NormalFloat',
  'FloatBorder',
  'SignColumn',
  'EndOfBuffer',
}

local function capture_highlight_groups()
  local captured = {}
  for _, group in ipairs(transparent_groups) do
    local ok, hl = pcall(vim.api.nvim_get_hl, 0, { name = group, link = false })
    if ok then
      captured[group] = hl
    end
  end
  return captured
end

local function set_transparent_backgrounds()
  for _, group in ipairs(transparent_groups) do
    local ok, hl = pcall(vim.api.nvim_get_hl, 0, { name = group, link = false })
    if ok and hl then
      local updated = vim.deepcopy(hl)
      updated.bg = 'NONE'
      vim.api.nvim_set_hl(0, group, updated)
    end
  end
end

local function restore_backgrounds()
  if not saved_highlight_groups then
    return
  end

  for _, group in ipairs(transparent_groups) do
    local hl = saved_highlight_groups[group]
    if hl then
      vim.api.nvim_set_hl(0, group, hl)
    end
  end
end

local function enable_transparency()
  saved_highlight_groups = capture_highlight_groups()
  set_transparent_backgrounds()
  vim.g.transparent_background_enabled = true
end

local function disable_transparency()
  restore_backgrounds()
  vim.g.transparent_background_enabled = false
end

local transparency_augroup = vim.api.nvim_create_augroup('user_transparency_toggle', { clear = true })

vim.api.nvim_create_autocmd('ColorScheme', {
  group = transparency_augroup,
  callback = function()
    if not vim.g.transparent_background_enabled then
      return
    end

    saved_highlight_groups = capture_highlight_groups()
    set_transparent_backgrounds()
  end,
})

if vim.g.transparent_background_enabled then
  enable_transparency()
end

vim.keymap.set('n', '<leader>tt', function()
  if vim.g.transparent_background_enabled then
    disable_transparency()
    vim.notify('Transparency disabled', vim.log.levels.INFO)
    return
  end

  enable_transparency()
  vim.notify('Transparency enabled', vim.log.levels.INFO)
end, { desc = '[T]oggle [T]ransparency' })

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

local comment_continuation_flags = { 'c', 'r', 'o' }

local function update_comment_continuation_flags(formatoptions, enabled)
  for _, flag in ipairs(comment_continuation_flags) do
    if enabled then
      if not formatoptions:find(flag, 1, true) then
        formatoptions = formatoptions .. flag
      end
    else
      formatoptions = formatoptions:gsub(flag, '')
    end
  end

  return formatoptions
end

local function apply_comment_continuation_to_buffer(bufnr)
  if not vim.api.nvim_buf_is_loaded(bufnr) or vim.bo[bufnr].buftype ~= '' then
    return
  end

  local formatoptions = vim.api.nvim_get_option_value('formatoptions', { buf = bufnr })
  formatoptions = update_comment_continuation_flags(formatoptions, vim.g.comment_continuation_enabled)
  vim.api.nvim_set_option_value('formatoptions', formatoptions, { buf = bufnr })
end

local function set_comment_continuation(enabled)
  local global_formatoptions = vim.api.nvim_get_option_value('formatoptions', { scope = 'global' })
  global_formatoptions = update_comment_continuation_flags(global_formatoptions, enabled)
  vim.api.nvim_set_option_value('formatoptions', global_formatoptions, { scope = 'global' })

  vim.g.comment_continuation_enabled = enabled

  for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
    apply_comment_continuation_to_buffer(bufnr)
  end
end

local comment_continuation_group = vim.api.nvim_create_augroup('user_comment_continuation', { clear = true })

vim.api.nvim_create_autocmd({ 'BufEnter', 'FileType' }, {
  group = comment_continuation_group,
  callback = function(event)
    apply_comment_continuation_to_buffer(event.buf)
  end,
})

set_comment_continuation(vim.g.comment_continuation_enabled)

vim.keymap.set('n', '<leader>tc', function()
  local enabled = not vim.g.comment_continuation_enabled
  set_comment_continuation(enabled)
  vim.notify(enabled and 'Comment continuation enabled' or 'Comment continuation disabled', vim.log.levels.INFO)
end, { desc = '[T]oggle [C]omment continuation' })

-- [P]review
local function run_live_preview_command(subcommand, target)
  local command = 'LivePreview ' .. subcommand
  if target then
    command = command .. ' ' .. vim.fn.fnameescape(target)
  end

  local ok = pcall(vim.cmd, command)
  if not ok then
    vim.notify('live-preview.nvim is not available', vim.log.levels.WARN)
    return false
  end

  return true
end

local function stop_live_preview()
  run_live_preview_command 'close'
end

local function pick_live_preview()
  run_live_preview_command 'pick'
end

local function preview_current_buffer()
  local file_path = vim.api.nvim_buf_get_name(0)
  if file_path == '' then
    vim.notify('Current buffer has no file to preview', vim.log.levels.WARN)
    return
  end

  if not run_live_preview_command 'close' then
    return
  end
  run_live_preview_command('start', file_path)
end

vim.keymap.set('n', '<leader>pl', stop_live_preview, { desc = '[P]review: [L]ights out' })
vim.keymap.set('n', '<leader>pp', pick_live_preview, { desc = '[P]review: [P]ick' })
vim.keymap.set('n', '<leader>pt', preview_current_buffer, { desc = '[P]review: [T]his' })

-- [G]it
local function run_gitsigns_command(subcommand)
  local ok = pcall(vim.cmd, 'Gitsigns ' .. subcommand)
  if not ok then
    vim.notify('gitsigns.nvim is not available', vim.log.levels.WARN)
    return false
  end

  return true
end

vim.keymap.set('n', '<leader>gg', function()
  run_gitsigns_command 'preview_hunk'
end, { desc = '[G]it: [G]et preview hunk' })

vim.keymap.set('n', '<leader>gn', function()
  run_gitsigns_command 'next_hunk'
end, { desc = '[G]it: [N]ext hunk' })

vim.keymap.set('n', '<leader>gp', function()
  run_gitsigns_command 'prev_hunk'
end, { desc = '[G]it: [P]revious hunk' })

vim.keymap.set('n', '<leader>gs', function()
  run_gitsigns_command 'stage_hunk'
end, { desc = '[G]it: [S]tage hunk' })

vim.keymap.set('n', '<leader>gr', function()
  run_gitsigns_command 'reset_hunk'
end, { desc = '[G]it: [R]evert hunk' })

vim.keymap.set('n', '<leader>gC', function()
  run_gitsigns_command 'reset_buffer'
end, { desc = '[G]it: [C]lear all [H]unks' })

vim.keymap.set('n', '<leader>gb', function()
  run_gitsigns_command 'blame_line'
end, { desc = '[G]it: [B]lame line' })

vim.keymap.set('n', '<leader>gd', function()
  run_gitsigns_command 'diffthis'
end, { desc = '[G]it: [D]iff this' })

-- [A]I (opencode)
-- Legacy custom OpenCode mappings (tmux port selection is no longer needed in v2).
--[[
local function set_opencode_keymaps()
  -- Primary ask
  vim.keymap.set({ 'n', 'x' }, '<leader>aa', function()
    if vim.bo.buftype == '' and vim.api.nvim_buf_get_name(0) ~= '' then
      local ok = pcall(vim.cmd, 'silent update')
      if not ok then
        vim.notify('Could not save current buffer before opencode ask', vim.log.levels.WARN)
        return
      end
    end
    vim.notify 'Saved current buffer. Ensure to save other buffers when being agentic.'
    require('opencode').ask('@this: ', { submit = true })
  end, { desc = '[A]I: [A]sk opencode' })

  -- Agent/session controls
  vim.keymap.set('n', '<leader>an', function()
    require('opencode').command 'session.new'
  end, { desc = '[A]I: [N]ew session' })
  vim.keymap.set('n', '<leader>al', function()
    require('opencode').select_server()
  end, { desc = '[A]I: [L]ist Opencode exports' })
  vim.keymap.set('n', '<leader>ap', function()
    local current_port = vim.g.opencode_opts and vim.g.opencode_opts.server and vim.g.opencode_opts.server.port

    vim.ui.input({
      prompt = 'Opencode port: ',
      default = current_port and tostring(current_port) or '',
    }, function(input)
      if not input then
        return
      end

      local trimmed = vim.trim(input)
      if trimmed == '' then
        return
      end

      local port = tonumber(trimmed)
      if not port or port < 1 or port > 65535 or port ~= math.floor(port) then
        vim.notify('Invalid port. Expected an integer between 1 and 65535.', vim.log.levels.ERROR)
        return
      end

      local ok = pcall(vim.api.nvim_cmd, { cmd = 'OpencodeSetPort', args = { tostring(port) } }, {})
      if not ok then
        vim.notify('Could not set opencode port', vim.log.levels.ERROR)
      end
    end)
  end, { desc = '[A]I: set [P]ort' })
end

set_opencode_keymaps()
--]]

-- OpenCode v2 discovers the shared server automatically; open its TUI to create or resume a session.
vim.keymap.set({ 'n', 'x' }, '<leader>aa', function()
  require('opencode').ask '@this: '
end, { desc = '[A]I: [A]sk OpenCode' })

vim.keymap.set('n', '<leader>an', function()
  vim.cmd 'vsplit term://opencode'
end, { desc = '[A]I: [N]ew OpenCode session' })

vim.keymap.set('n', '<leader>al', function()
  require('opencode').select()
end, { desc = '[A]I: [L]ist OpenCode actions' })

vim.keymap.set('n', '<leader>ap', function()
  vim.cmd 'vsplit term://opencode --continue'
end, { desc = '[A]I: OpenCode session [P]ane' })
