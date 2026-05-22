return {
  'spacedentist/resolve.nvim',
  event = { 'BufReadPre', 'BufNewFile' },
  config = function()
    local function find_quickfix_window()
      for _, wininfo in ipairs(vim.fn.getwininfo()) do
        if wininfo.quickfix == 1 then
          return wininfo.winid
        end
      end
    end

    local function attach_diff_popup_guards()
      local winid = vim.api.nvim_get_current_win()
      if not vim.api.nvim_win_is_valid(winid) then
        return
      end

      local win_config = vim.api.nvim_win_get_config(winid)
      if win_config.relative == '' then
        return
      end

      local bufnr = vim.api.nvim_win_get_buf(winid)
      if vim.bo[bufnr].buftype ~= 'terminal' then
        return
      end

      local function close_popup()
        if vim.api.nvim_win_is_valid(winid) then
          vim.api.nvim_win_close(winid, true)
        end
      end

      local function warn_readonly()
        vim.notify('Resolve diff preview is read-only. Press q or <Esc> to close it.', vim.log.levels.INFO)
      end

      for _, key in ipairs { 'q', '<Esc>' } do
        vim.keymap.set('n', key, close_popup, { buffer = bufnr, nowait = true, silent = true, desc = 'Close resolve diff preview' })
        vim.keymap.set('t', key, close_popup, { buffer = bufnr, nowait = true, silent = true, desc = 'Close resolve diff preview' })
      end

      for _, key in ipairs { 'i', 'a', 'I', 'A', 'o', 'O' } do
        vim.keymap.set('n', key, warn_readonly, { buffer = bufnr, nowait = true, silent = true, desc = 'Resolve diff preview is read-only' })
      end
    end

    local function show_diff(action)
      action()
      attach_diff_popup_guards()
    end

    local function open_conflict_list()
      require('resolve').list_conflicts()

      local qf_winid = find_quickfix_window()
      if not qf_winid or not vim.api.nvim_win_is_valid(qf_winid) then
        return
      end

      local qf_bufnr = vim.api.nvim_win_get_buf(qf_winid)

      local function close_list()
        if find_quickfix_window() then
          vim.cmd 'cclose'
        end
      end

      local function jump_and_close()
        local index = vim.api.nvim_win_get_cursor(qf_winid)[1]
        vim.cmd('cc ' .. index)
        vim.cmd 'cclose'
      end

      vim.keymap.set('n', 'q', close_list, { buffer = qf_bufnr, silent = true, desc = 'Close conflict list' })
      vim.keymap.set('n', '<Esc>', close_list, { buffer = qf_bufnr, silent = true, desc = 'Close conflict list' })
      vim.keymap.set('n', '<CR>', jump_and_close, { buffer = qf_bufnr, silent = true, desc = 'Jump to conflict and close list' })
      vim.keymap.set('n', '<2-LeftMouse>', jump_and_close, { buffer = qf_bufnr, silent = true, desc = 'Jump to conflict and close list' })
    end

    local conflict_keys = {
      {
        ']x',
        function()
          require('resolve').next_conflict()
        end,
        'Next conflict',
      },
      {
        '[x',
        function()
          require('resolve').prev_conflict()
        end,
        'Previous conflict',
      },
      {
        '<leader>gco',
        function()
          require('resolve').choose_ours()
        end,
        'Choose ours',
      },
      {
        '<leader>gct',
        function()
          require('resolve').choose_theirs()
        end,
        'Choose theirs',
      },
      {
        '<leader>gcb',
        function()
          require('resolve').choose_both()
        end,
        'Choose both',
      },
      {
        '<leader>gcB',
        function()
          require('resolve').choose_both_reverse()
        end,
        'Choose both reverse',
      },
      {
        '<leader>gcm',
        function()
          require('resolve').choose_base()
        end,
        'Choose base',
      },
      {
        '<leader>gcn',
        function()
          require('resolve').choose_none()
        end,
        'Choose none',
      },
      { '<leader>gcl', open_conflict_list, 'List conflicts' },
      {
        '<leader>gcdo',
        function()
          show_diff(require('resolve').show_diff_ours)
        end,
        'Diff ours',
      },
      {
        '<leader>gcdt',
        function()
          show_diff(require('resolve').show_diff_theirs)
        end,
        'Diff theirs',
      },
      {
        '<leader>gcdb',
        function()
          show_diff(require('resolve').show_diff_both)
        end,
        'Diff both',
      },
      {
        '<leader>gcdv',
        function()
          show_diff(require('resolve').show_diff_ours_vs_theirs)
        end,
        'Diff ours to theirs',
      },
      {
        '<leader>gcdV',
        function()
          show_diff(require('resolve').show_diff_theirs_vs_ours)
        end,
        'Diff theirs to ours',
      },
    }

    local function set_conflict_keymaps(bufnr)
      for _, mapping in ipairs(conflict_keys) do
        vim.keymap.set('n', mapping[1], mapping[2], { buffer = bufnr, silent = true, desc = '[G]it [C]onflict: ' .. mapping[3] })
      end
    end

    local function clear_conflict_keymaps(bufnr)
      for _, mapping in ipairs(conflict_keys) do
        pcall(vim.keymap.del, 'n', mapping[1], { buffer = bufnr })
      end
    end

    require('resolve').setup {
      default_keymaps = false,
      on_conflict_detected = function(info)
        set_conflict_keymaps(info.bufnr)
      end,
      on_conflicts_resolved = function(info)
        clear_conflict_keymaps(info.bufnr)
      end,
    }
  end,
}
