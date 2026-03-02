return {
  "NickvanDyke/opencode.nvim",
  dependencies = {
    -- Recommended for `ask()` and `select()`.
    -- Required for `snacks` provider.
    ---@module 'snacks' <- Loads `snacks.nvim` types for configuration intellisense.
    { "folke/snacks.nvim", opts = { input = {}, picker = {}, terminal = {} } },
  },
  config = function()
    local function parse_port(value)
      local port = tonumber(value)
      if port and port > 0 and port < 65536 then
        return port
      end
      return nil
    end

    local function tmux_capture(command)
      local result = vim.system(command, { text = true }):wait()
      if result.code ~= 0 then
        return nil
      end
      return vim.trim(result.stdout or "")
    end

    local function tmux_resolve_session_port(session_name)
      if not session_name or session_name == "" then
        return nil, nil
      end

      local tmux_option_port = parse_port(tmux_capture({ "tmux", "show-options", "-qv", "-t", session_name, "@opencode_port" }))
      if tmux_option_port then
        return tmux_option_port, "tmux:" .. session_name .. ":@opencode_port"
      end

      local tmux_env_value = tmux_capture({ "tmux", "show-environment", "-t", session_name, "OPENCODE_PORT" })
      if tmux_env_value and tmux_env_value:match("^OPENCODE_PORT=") then
        local tmux_env_port = parse_port(tmux_env_value:match("^OPENCODE_PORT=(%d+)$"))
        if tmux_env_port then
          return tmux_env_port, "tmux:" .. session_name .. ":OPENCODE_PORT"
        end
      end

      return nil, nil
    end

    local function tmux_list_sessions()
      local raw = tmux_capture({ "tmux", "list-sessions", "-F", "#{session_name}" })
      if not raw or raw == "" then
        return {}
      end

      local sessions = {}
      for session_name in raw:gmatch("[^\r\n]+") do
        if session_name ~= "" then
          table.insert(sessions, session_name)
        end
      end
      return sessions
    end

    local function set_active_opencode_port(port, source)
      vim.env.OPENCODE_PORT = tostring(port)

      vim.g.opencode_opts = vim.g.opencode_opts or {}
      vim.g.opencode_opts.server = vim.g.opencode_opts.server or {}
      vim.g.opencode_opts.server.port = port

      local config_ok, config = pcall(require, "opencode.config")
      if config_ok and config.opts then
        config.opts.server = config.opts.server or {}
        config.opts.server.port = port
      end

      local events_ok, events = pcall(require, "opencode.events")
      if events_ok and events and type(events.connect) == "function" then
        events.connect({
          port = port,
          cwd = vim.fn.getcwd(),
          title = source,
          subagents = {},
        })
      end

      vim.notify("opencode: active server set to port " .. port .. " (" .. source .. ")", vim.log.levels.INFO)
    end

    local function resolve_exported_opencode_port()
      if vim.fn.executable("tmux") == 1 and vim.env.TMUX then
        local session_name = tmux_capture({ "tmux", "display-message", "-p", "#S" })
        local tmux_session_port, tmux_session_source = tmux_resolve_session_port(session_name)
        if tmux_session_port then
          return tmux_session_port, tmux_session_source
        end
      end

      local env_port = parse_port(vim.env.OPENCODE_PORT)
      if env_port then
        return env_port, "env"
      end

      if vim.fn.executable("tmux") ~= 1 or not vim.env.TMUX then
        return nil, nil
      end

      local tmux_option_port = parse_port(tmux_capture({ "tmux", "show-options", "-gqv", "@opencode_port" }))
      if tmux_option_port then
        return tmux_option_port, "tmux:@opencode_port"
      end

      local tmux_env_value = tmux_capture({ "tmux", "show-environment", "-g", "OPENCODE_PORT" })
      if tmux_env_value and tmux_env_value:match("^OPENCODE_PORT=") then
        local tmux_env_port = parse_port(tmux_env_value:match("^OPENCODE_PORT=(%d+)$"))
        if tmux_env_port then
          return tmux_env_port, "tmux:OPENCODE_PORT"
        end
      end

      return nil, nil
    end

    local opencode_port, port_source = resolve_exported_opencode_port()

    ---@type opencode.Opts
    vim.g.opencode_opts = {
      server = {
        port = opencode_port,
      },
    }

    vim.api.nvim_create_user_command("OpencodeTmuxSelect", function()
      if vim.fn.executable("tmux") ~= 1 or not vim.env.TMUX then
        vim.notify("opencode: tmux is not available in this Neovim session", vim.log.levels.WARN)
        return
      end

      local current_session = tmux_capture({ "tmux", "display-message", "-p", "#S" })
      local items = {}
      for _, session_name in ipairs(tmux_list_sessions()) do
        local port, source = tmux_resolve_session_port(session_name)
        if port then
          table.insert(items, {
            session = session_name,
            port = port,
            source = source,
            current = current_session == session_name,
          })
        end
      end

      if #items == 0 then
        vim.notify("opencode: no tmux sessions export @opencode_port or OPENCODE_PORT", vim.log.levels.WARN)
        return
      end

      table.sort(items, function(a, b)
        if a.current ~= b.current then
          return a.current
        end
        return a.session < b.session
      end)

      vim.ui.select(items, {
        prompt = "Select tmux opencode server:",
        format_item = function(item)
          local marker = item.current and "*" or " "
          return string.format("%s %s -> :%d", marker, item.session, item.port)
        end,
      }, function(choice)
        if not choice then
          return
        end
        set_active_opencode_port(choice.port, choice.source)
      end)
    end, { desc = "Select exported tmux opencode server" })

    vim.api.nvim_create_user_command("OpencodeTmuxNew", function(opts)
      if vim.fn.executable("tmux") ~= 1 then
        vim.notify("opencode: tmux is not installed", vim.log.levels.ERROR)
        return
      end

      local requested = opts.args ~= "" and parse_port(opts.args) or nil
      local used = {}
      for _, session_name in ipairs(tmux_list_sessions()) do
        local port = parse_port(tmux_capture({ "tmux", "show-options", "-qv", "-t", session_name, "@opencode_port" }))
        if port then
          used[port] = true
        end
      end

      local port = requested
      if not port then
        port = 4100
        while used[port] do
          port = port + 1
        end
      end

      local session_name = "opencode-" .. port
      local has_session = vim.system({ "tmux", "has-session", "-t", session_name }, { text = true }):wait()
      if has_session.code == 0 then
        vim.notify("opencode: tmux session already exists: " .. session_name, vim.log.levels.WARN)
        return
      end

      local launch = vim.system({
        "tmux", "new-session", "-d", "-s", session_name,
        "env OPENCODE_PORT=" .. port .. " opencode -c --port " .. port,
      }, { text = true }):wait()
      if launch.code ~= 0 then
        vim.notify("opencode: failed to create tmux session " .. session_name, vim.log.levels.ERROR)
        return
      end

      vim.system({ "tmux", "set-option", "-q", "-t", session_name, "@opencode_port", tostring(port) }, { text = true }):wait()
      vim.system({ "tmux", "set-environment", "-t", session_name, "OPENCODE_PORT", tostring(port) }, { text = true }):wait()

      set_active_opencode_port(port, "tmux:" .. session_name .. ":@opencode_port")
      vim.notify("opencode: started tmux session " .. session_name .. " on port " .. port, vim.log.levels.INFO)
    end, {
      nargs = "?",
      desc = "Create detached tmux opencode server",
    })

    vim.api.nvim_create_user_command("OpencodePort", function()
      if opencode_port then
        vim.notify("opencode: using exported port " .. opencode_port .. " (" .. port_source .. ")", vim.log.levels.INFO)
      else
        vim.notify("opencode: no exported port found; provider disabled", vim.log.levels.WARN)
      end
    end, { desc = "Show resolved opencode port" })

    if not opencode_port then
      vim.schedule(function()
        vim.notify("opencode: no exported port found; provider disabled", vim.log.levels.WARN)
      end)
    end
  end,
}
