local raw_header = {
  '',
  [[{n}                   _   _       _                            {/}]],
  [[{n}                  | \ | |_   _(_)_ __ ___                   {/}]],
  [[{n}                  |  \| \ \ / / | '_ ` _ \                  {/}]],
  [[{n}                  | |\  |\ V /| | | | | | |                 {/}]],
  [[{n}                  |_| \_| \_/ |_|_| |_| |_|                 {/}]],
  [[                                                            ]],
  [[                 .@@@@@@@@@===--==@@@@@@@@@.                ]],
  [[              .#@@@@#                  *@@@@@+              ]],
  [[             %@@%-                         @@@@+            ]],
  [[      {b}:+*++*##@@@@@@@{/}{bl}@@@@@@@%-{/}               *@@@           ]],
  [[      {b}#%%+-=@@@@@@@@@@@@@@@{/}{bl}@@@@@@@@@@@={/}        #@@.         ]],
  [[      {bd}@+{/}                   {b}:@@@@@@{/}{bl}@@@@@@@{/}       -@@.        ]],
  [[      {bd}#@ :{/}                           {b}-@@{/}{bl}@@@@-{/}    .@@        ]],
  [[       {bd}@@ .{/}                              {b}%@{/}{bl}@@%{/}    :@@       ]],
  [[      -{bd}@@#::{/}                 {b}.+%@@@@@%###**@{/}{bl}@@@-{/}   -@@      ]],
  [[      @%{bd}@@ ::{/}             {b}-###*++++++*##%%%#@@{/}{bl}@@.{/}   @@      ]],
  [[     .@={bd}@@@ .:.{/}        {b}-#%#+-          {/}/@@\  {b}.@{/}@@   =@*     ]],
  [[    .#@ {bd}:@@%  ::.     {/}{b}*@*.{/}     /@@\    @- @#  :@@+   @@.    ]],
  [[    .@@  {bd}+@@%   .::.{/}{b}.*#.{/}      /@@@@.   @@  @   @@@   @@.    ]],
  [[    .#@   {bd}*@@@     .-{/}{b}*{/}        @@  @@.  @@  @   +@@   @@.    ]],
  [[     :@-   {bd}*@@#    *{/}{b}={/}         @#   @\  \@  @   +@@   @#     ]],
  [[      @@    {bd}*@@%   .{/}          @@#  @@   \@@/    @@   @@     ]],
  [[      +@.    {bd}#@@@* :{/}          \@#  @/         .@@=  @@      ]],
  [[       @@     {bd}\@@@@@{/}.          \@@@@          @@@  @@.      ]],
  [[        @#      \@@@@@#         =@@/  \__   @@@@  @@+       ]],
  [[        =@%       \@@@@@@:                @@@@@  @@@        ]],
  [[         :@@:        *@@@@@+         :@@@@@@#   @@#         ]],
  [[           @@@.        :@@@@     +@@@@@@*     @@@:          ]],
  [[            -@@@     {b}/{/}@@@@+     @@@@@{b}\{/}     @@@:             ]],
  [[              =@@{b}__@@@@@@@{/}*++***#{b}#@@@@@@__{/}@@@:              ]],
  [[               +@@@@@@:-==-*#*+++-:@@@@@@@-                 ]],
  '',
}

local dashboard_color_ns = vim.api.nvim_create_namespace 'dashboard_art_colors'

local tag_styles = {
  n = { fg = '#5fb950', bold = true },
  b = { fg = '#0A599C' },
  bl = { fg = '#0E7CAC' },
  bd = { fg = '#063764' },
  g = { fg = '#1F1F1F' },
  gl = { fg = '#2E2632' },
}

local footer_messages = {
  { 'Now in 4k' },
  {
    [[  __   __  ]],
    [[ /  \_/  \ ]],
    [[ \       / ]],
    [[  \ her /  ]],
    [[   \   /   ]],
    [[    \_/    ]],
  },
  { 'Remember to draw your heart out.' },
  { 'Monkey see Monkey type.' },
  { 'It sounds like: <insert_early_2000s_thing>' },
  { 'C D E F G A B' },
}
local footer_seeded = false

-- Helpers: footer
local function random_footer()
  if not footer_seeded then
    math.randomseed(vim.uv.hrtime())
    footer_seeded = true
  end

  return vim.list_extend({ '' }, footer_messages[math.random(#footer_messages)])
end

-- Helpers: header parsing
local function parse_header_line(line)
  local clean_parts = {}
  local segments = {}
  local active_group = nil
  local active_start = nil
  local col = 0
  local cursor = 1

  while cursor <= #line do
    local tag_start, tag_end, tag_name = line:find('{([^}]+)}', cursor)
    if not tag_start then
      local chunk = line:sub(cursor)
      table.insert(clean_parts, chunk)
      col = col + #chunk
      break
    end

    if tag_start > cursor then
      local chunk = line:sub(cursor, tag_start - 1)
      table.insert(clean_parts, chunk)
      col = col + #chunk
    end

    if tag_name == '/' then
      if active_group then
        table.insert(segments, {
          group = active_group,
          start_col = active_start,
          end_col = col,
        })
        active_group = nil
        active_start = nil
      end
    elseif not tag_styles[tag_name] then
      local chunk = line:sub(tag_start, tag_end)
      table.insert(clean_parts, chunk)
      col = col + #chunk
    else
      if active_group then
        table.insert(segments, {
          group = active_group,
          start_col = active_start,
          end_col = col,
        })
      end
      active_group = tag_name
      active_start = col
    end

    cursor = tag_end + 1
  end

  if active_group then
    table.insert(segments, {
      group = active_group,
      start_col = active_start,
      end_col = col,
    })
  end

  return table.concat(clean_parts), segments
end

local function parse_header(lines)
  local parsed_header = {}
  local parsed_segments = {}

  for i, line in ipairs(lines) do
    parsed_header[i], parsed_segments[i] = parse_header_line(line)
  end

  return parsed_header, parsed_segments
end

local header, header_segments = parse_header(raw_header)

-- Helpers: highlights
local function highlight_name(tag)
  return 'DashArt' .. tag
end

local function set_dashboard_highlights()
  for tag, style in pairs(tag_styles) do
    vim.api.nvim_set_hl(0, highlight_name(tag), style)
  end

  vim.api.nvim_set_hl(0, 'DashboardRecentShortcut', { fg = '#0B62AE' })
end

local function add_segment_highlight(buf, row, start_col, end_col, group)
  if not group or end_col <= start_col then
    return
  end

  vim.api.nvim_buf_set_extmark(buf, dashboard_color_ns, row, start_col, {
    end_col = end_col,
    hl_group = group,
    priority = 200,
  })
end

local function highlight_header_segments(buf)
  vim.api.nvim_buf_clear_namespace(buf, dashboard_color_ns, 0, -1)

  local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  local search_from = 1

  for header_index, header_line in ipairs(header) do
    local segments = header_segments[header_index]
    if header_line:find '%S' and segments and #segments > 0 then
      for line_index = search_from, #lines do
        local rendered_start = lines[line_index]:find(header_line, 1, true)
        if rendered_start then
          local row = line_index - 1
          local offset = rendered_start - 1

          for _, segment in ipairs(segments) do
            add_segment_highlight(buf, row, offset + segment.start_col, offset + segment.end_col, highlight_name(segment.group))
          end

          search_from = line_index + 1
          break
        end
      end
    end
  end
end

local function center_dashboard_line(line)
  local width = vim.api.nvim_win_get_width(0)
  local padding = math.max(math.floor((width - vim.fn.strdisplaywidth(line)) / 2), 0)

  return (' '):rep(padding) .. line
end

local function insert_datetime_preview(buf)
  local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  local package_line = nil

  for i, line in ipairs(lines) do
    if line:find '^%s*Plugins:' or line:find '^%s*neovim loaded' then
      package_line = i
      break
    end
  end

  if not package_line then
    return
  end

  local next_line = lines[package_line + 1]
  if next_line and next_line:find '^%s*Date:' then
    return
  end

  local was_modifiable = vim.bo[buf].modifiable
  local preview = center_dashboard_line(os.date 'Date: %a %b %d, %Y  Time: %H:%M')

  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, package_line, package_line, false, { preview })
  vim.api.nvim_buf_add_highlight(buf, 0, 'Comment', package_line, 0, -1)
  vim.bo[buf].modifiable = was_modifiable
  vim.bo[buf].modified = false
end

-- Helpers: command
local function reload_dashboard()
  package.loaded['plugins.dashboard-nvim'] = nil

  local ok, spec = pcall(require, 'plugins.dashboard-nvim')
  if not ok then
    vim.notify(('Dashboard preview reload failed: %s'):format(spec), vim.log.levels.ERROR)
    return
  end

  if type(spec.config) == 'function' then
    spec.config()
  end

  vim.cmd 'Dashboard'
end

return {
  'nvimdev/dashboard-nvim',
  event = 'VimEnter',
  config = function()
    require('dashboard').setup {
      theme = 'hyper',
      change_to_vcs_root = true,
      shortcut_type = 'letter',
      shuffle_letter = false,
      letter_list = 'asd',
      hide = {
        statusline = true,
        tabline = true,
        winbar = true,
      },
      config = {
        -- Paint exact ASCII segments with raw_header tags: {n}, {b}, {bl}, {bd}, {g}, {gl}; close with {/}.
        header = header,
        shortcut = {
          { desc = '[Files] ', group = 'Label', key = 'f', action = 'Telescope find_files' },
          { desc = '[Recent] ', group = 'DashboardRecentShortcut', key = 'r', action = 'Telescope oldfiles' },
          { desc = '[Config] ', group = 'Number', key = 'c', action = 'Oil ' .. vim.fn.stdpath 'config' },
          { desc = '[Lazy] ', group = 'Special', key = 'l', action = 'Lazy' },
          { desc = '[Update] ', group = '@property', key = 'u', action = 'Lazy update' },
        },
        packages = { enable = true },
        project = { enable = false },
        mru = {
          enable = true,
          limit = 3,
          label = ' Recent Files:',
          cwd_only = false,
        },
        footer = random_footer,
      },
    }

    set_dashboard_highlights()

    local dashboard_group = vim.api.nvim_create_augroup('DashboardCustomColors', { clear = true })

    vim.api.nvim_create_autocmd('ColorScheme', {
      group = dashboard_group,
      callback = set_dashboard_highlights,
    })

    vim.api.nvim_create_autocmd('User', {
      group = dashboard_group,
      pattern = 'DashboardLoaded',
      callback = function()
        set_dashboard_highlights()
        local buf = vim.api.nvim_get_current_buf()
        if vim.bo[buf].filetype ~= 'dashboard' then
          return
        end
        insert_datetime_preview(buf)
        highlight_header_segments(buf)
      end,
    })

    vim.api.nvim_create_user_command('DashboardPreview', reload_dashboard, {
      desc = 'Reload dashboard config and open dashboard',
      force = true,
    })
  end,
  dependencies = { { 'nvim-tree/nvim-web-devicons' } },
}
