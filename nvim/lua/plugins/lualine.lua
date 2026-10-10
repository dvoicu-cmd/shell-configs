return {
  'nvim-lualine/lualine.nvim',
  dependencies = { 'nvim-tree/nvim-web-devicons' },
  opts = {
    options = {
      theme = (function()
        local colors = {
          bg = '#2e2e2e',
          bg_light = '#3a3a3a',
          fg = '#d0d0d0',
          black = '#0f0f0f',
          blue = '#4f90e6',
          green = '#56b85b',
          red = '#e05f5f',
          orange = '#e0a058',
        }

        return {
          normal = {
            a = { bg = colors.blue, fg = colors.black, gui = 'bold' },
            b = { bg = colors.bg_light, fg = colors.fg },
            c = { bg = colors.bg, fg = colors.fg },
          },
          insert = {
            a = { bg = colors.green, fg = colors.black, gui = 'bold' },
            b = { bg = colors.bg_light, fg = colors.fg },
            c = { bg = colors.bg, fg = colors.fg },
          },
          visual = {
            a = { bg = colors.orange, fg = colors.black, gui = 'bold' },
            b = { bg = colors.bg_light, fg = colors.fg },
            c = { bg = colors.bg, fg = colors.fg },
          },
          replace = {
            a = { bg = colors.red, fg = colors.black, gui = 'bold' },
            b = { bg = colors.bg_light, fg = colors.fg },
            c = { bg = colors.bg, fg = colors.fg },
          },
          inactive = {
            a = { bg = colors.bg, fg = colors.fg, gui = 'bold' },
            b = { bg = colors.bg, fg = colors.fg },
            c = { bg = colors.bg, fg = colors.fg },
          },
        }
      end)(),
    },
    sections = {
      lualine_a = { 'mode' },
      lualine_b = { 'branch', 'diff' },
      lualine_c = { 'filename' },
      lualine_x = {
        {
          function()
            if vim.g.opencode_session_directory ~= vim.fn.getcwd() then
              return ''
            end
            local name = vim.g.opencode_session_name
            local agent = vim.g.opencode_session_agent
            return name and ('OC: ' .. vim.fn.strcharpart(name, 0, 28) .. (agent and (' [' .. agent .. ']') or '')) or ''
          end,
        },
        { 'diagnostics', sources = { 'nvim_diagnostic' } },
        'filetype',
      },
      lualine_y = {
        {
          function()
            local profiles = {
              mother = {
                normal = '•_•',
                insert = '•‿•',
                visual = '-_-',
                replace = '>_<',
                command = '•_•',
                other = '•_•',
              },
              rogue = {
                normal = '◕‿◕✿',
                insert = '>‿◕✿',
                visual = '◠‿◠✿',
                replace = '>_<✿',
                command = '◕.◕✿',
                other = '◕_◕✿',
              },
            }
            local profile = vim.g.lualine_face_profile
            local faces = profiles[profile]
            local mode = vim.fn.mode()
            if mode:match '^[vV\22]' then
              return faces.visual
            end
            if mode:match '^R' then
              return faces.replace
            end
            if mode:match '^i' then
              return faces.insert
            end
            if mode:match '^c' then
              return faces.command
            end
            return faces.normal
          end,
        },
      },
      lualine_z = { 'location', 'progress' },
    },
  },
}
