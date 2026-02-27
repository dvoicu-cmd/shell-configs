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

    local function resolve_exported_opencode_port()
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
      port = opencode_port,
      --provider = {
      --  enabled = false,
      --},
    }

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
