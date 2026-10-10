return {
  'NickvanDyke/opencode.nvim',
  dependencies = {
    { 'folke/snacks.nvim', opts = { input = {}, picker = {}, terminal = {} } },
  },
  config = function()
    ---@type opencode.Opts
    vim.g.opencode_opts = { server = { start = false } }

    local selected_session
    local ask_target
    local server = require 'opencode.server'
    local Promise = require 'opencode.promise'

    local function save_buffers()
      local ok, err = pcall(vim.cmd, 'wall')
      if not ok then
        return false, tostring(err)
      end
      for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
        if vim.api.nvim_buf_is_loaded(bufnr) and vim.bo[bufnr].buftype == '' and vim.bo[bufnr].modified then
          return false, 'Buffer is still modified: ' .. (vim.api.nvim_buf_get_name(bufnr) or '')
        end
      end
      return true
    end

    local function model_name(model)
      local name = model.providerID .. '/' .. model.id
      return model.variant and (name .. '#' .. model.variant) or name
    end

    local function select_session(session, directory)
      selected_session = { id = session.id, directory = directory }
      vim.g.opencode_session_name = vim.trim((session.title or 'Untitled'):gsub('[\r\n]+', ' '))
      vim.g.opencode_session_agent = session.agent
      vim.g.opencode_session_directory = directory
      vim.cmd.redrawstatus()
    end

    local function load_models(connected, directory)
      -- The plugin's jobstart-based curl parser truncates large model catalogs.
      return Promise.new(function(resolve, reject)
        local command = {
          'curl',
          '-sS',
          '--fail-with-body',
          '--max-time',
          '30',
          '-H',
          'Accept: application/json',
          '-H',
          'x-opencode-directory: ' .. vim.uri_encode(directory),
        }
        if connected.password and connected.password ~= '' then
          vim.list_extend(command, { '--user', (connected.username or 'opencode') .. ':' .. connected.password })
        end
        table.insert(command, connected.url .. '/api/model')
        vim.system(
          command,
          { text = true },
          vim.schedule_wrap(function(result)
            if result.code ~= 0 then
              reject('Could not load models: ' .. vim.trim(result.stderr or ''):sub(1, 200))
              return
            end
            local ok, response = pcall(vim.json.decode, result.stdout or '')
            if not ok or type(response) ~= 'table' or type(response.data) ~= 'table' or not response.location or response.location.directory ~= directory then
              reject('Invalid model catalog for ' .. directory)
              return
            end
            resolve(response.data)
          end)
        )
      end)
    end

    function server:resolve_session()
      local target = ask_target or selected_session
      if not target or target.directory ~= vim.fn.getcwd() then
        return Promise.reject 'Select an OpenCode session with <leader>as or create one with <leader>an'
      end

      return self:request('/api/session/' .. target.id, 'GET'):next(function(response)
        local session = response and response.data
        if session and session.location and session.location.directory == target.directory and not (session.time and session.time.archived) then
          return session
        end
        return Promise.reject 'Selected OpenCode session is unavailable; select another with <leader>as'
      end)
    end

    local prompt = server.prompt
    function server:prompt(session_id, text)
      -- V2's prompt endpoint accepts only text; explicitly apply this session's
      -- agent and model before the turn instead of inheriting a client default.
      return self
        :request('/api/session/' .. session_id, 'GET')
        :next(function(response)
          local session = response and response.data
          if not session or type(session.agent) ~= 'string' or type(session.model) ~= 'table' or not session.model.id or not session.model.providerID then
            return Promise.reject 'This session has no agent or model; select both in OpenCode before asking'
          end
          return self
            :request('/api/session/' .. session_id .. '/agent', 'POST', { agent = session.agent })
            :next(function()
              return self:request('/api/session/' .. session_id .. '/model', 'POST', { model = session.model })
            end)
            :next(function()
              return self:request('/api/session/' .. session_id, 'GET')
            end)
            :next(function(confirmed)
              local current = confirmed and confirmed.data
              local model = current and current.model
              if
                not current
                or current.agent ~= session.agent
                or not model
                or model.id ~= session.model.id
                or model.providerID ~= session.model.providerID
                or model.variant ~= session.model.variant
              then
                return Promise.reject 'OpenCode did not retain this session’s agent and model; prompt not sent'
              end
              local saved, err = save_buffers()
              if not saved then
                return Promise.reject('Could not save buffers before sending to OpenCode: ' .. err)
              end
              return prompt(self, session_id, text)
            end)
        end)
        :finally(function()
          if ask_target and ask_target.id == session_id then
            ask_target = nil
          end
        end)
    end

    local ask_ui = require 'opencode.ui.ask'
    local original_ask = ask_ui.ask
    function ask_ui.ask(default, context)
      local directory = vim.fn.getcwd()
      return context.server
        :resolve_session()
        :catch(function(err)
          context:resume()
          return Promise.reject(err)
        end)
        :next(function(session)
          if vim.fn.getcwd() ~= directory then
            context:resume()
            return Promise.reject 'Neovim changed directories before opening the OpenCode prompt'
          end
          if type(session.agent) ~= 'string' or type(session.model) ~= 'table' or not session.model.id or not session.model.providerID then
            context:resume()
            return Promise.reject 'This session has no agent or model; select both in OpenCode before asking'
          end
          local saved, err = save_buffers()
          if not saved then
            context:resume()
            return Promise.reject('Could not save buffers before asking OpenCode: ' .. err)
          end

          select_session(session, directory)
          ask_target = { id = session.id, directory = directory }
          local title = vim.fn.strcharpart(vim.g.opencode_session_name, 0, 45)
          require('opencode.config').opts.ask.prompt = 'Ask OpenCode [' .. title .. ']: '
          vim.notify('OpenCode agent: ' .. session.agent .. ' · model: ' .. model_name(session.model), vim.log.levels.INFO)
          return original_ask(default, context):catch(function(err)
            ask_target = nil
            return Promise.reject(err)
          end)
        end)
    end

    local function choose_session_settings(change)
      local directory = vim.fn.getcwd()
      local target = change and selected_session or nil
      if change and (not target or target.directory ~= directory) then
        vim.notify('Select an OpenCode session with <leader>as before changing its agent or model', vim.log.levels.WARN)
        return
      end

      local function still_here()
        if
          vim.fn.getcwd() == directory and (not change or (selected_session and selected_session.id == target.id and selected_session.directory == directory))
        then
          return true
        end
        vim.notify('OpenCode session selection or directory changed; settings not applied', vim.log.levels.WARN)
        return false
      end

      require('opencode.server.discovery')
        .get()
        :next(function(connected)
          local current = change
              and connected:request('/api/session/' .. target.id, 'GET'):next(function(response)
                local session = response and response.data
                if not session or not session.location or session.location.directory ~= directory or (session.time and session.time.archived) then
                  return Promise.reject 'Selected OpenCode session is unavailable; select another with <leader>as'
                end
                return { session = session }
              end)
            or Promise.resolve {}
          return current:next(function(result)
            return Promise.all({
              connected:request('/api/agent', 'GET'),
              load_models(connected, directory),
              connected:get_sessions():catch(function()
                return {}
              end),
            }):next(function(results)
              return { server = connected, agents = results[1].data, models = results[2], sessions = results[3], current = result.session }
            end)
          end)
        end)
        :next(function(data)
          if not still_here() then
            return
          end
          local recent_agents, recent_models, recent_variants = {}, {}, {}
          for index, session in ipairs(data.sessions) do
            if not (session.time and session.time.archived) and session.location and session.location.directory == directory then
              if session.agent and not recent_agents[session.agent] then
                recent_agents[session.agent] = index
              end
              local model = session.model
              if model and model.id and model.providerID then
                local key = model.providerID .. '/' .. model.id
                recent_models[key] = recent_models[key] or index
                recent_variants[key] = recent_variants[key] or {}
                local variant = model.variant or ''
                recent_variants[key][variant] = recent_variants[key][variant] or index
              end
            end
          end
          local agents = {}
          for _, agent in ipairs(data.agents or {}) do
            if not agent.hidden and (agent.mode == 'primary' or agent.mode == 'all') then
              table.insert(agents, agent)
            end
          end
          table.sort(agents, function(a, b)
            local a_rank = data.current and data.current.agent == a.id and 0 or recent_agents[a.id] or math.huge
            local b_rank = data.current and data.current.agent == b.id and 0 or recent_agents[b.id] or math.huge
            if a_rank ~= b_rank then
              return a_rank < b_rank
            end
            return a.name < b.name
          end)
          if #agents == 0 then
            vim.notify('No primary OpenCode agents available', vim.log.levels.WARN)
            return
          end

          vim.ui.select(agents, {
            prompt = change and 'Change OpenCode session — agent:' or 'New OpenCode session — agent:',
            format_item = function(agent)
              return agent.name .. ' [' .. agent.id .. ']'
            end,
          }, function(agent)
            if not agent or not still_here() then
              return
            end

            local models = {}
            for _, model in ipairs(data.models or {}) do
              if model.enabled and model.status ~= 'deprecated' then
                table.insert(models, model)
              end
            end
            table.sort(models, function(a, b)
              local current_model = data.current and data.current.model
              local a_rank = current_model and current_model.providerID == a.providerID and current_model.id == a.id and 0
                or recent_models[a.providerID .. '/' .. a.id]
                or math.huge
              local b_rank = current_model and current_model.providerID == b.providerID and current_model.id == b.id and 0
                or recent_models[b.providerID .. '/' .. b.id]
                or math.huge
              if a_rank ~= b_rank then
                return a_rank < b_rank
              end
              return a.providerID .. '/' .. a.name < b.providerID .. '/' .. b.name
            end)
            if #models == 0 then
              vim.notify('No enabled OpenCode models available', vim.log.levels.WARN)
              return
            end

            vim.ui.select(models, {
              prompt = change and 'Change OpenCode session — model:' or 'New OpenCode session — model:',
              format_item = function(model)
                return model.providerID .. '/' .. model.name .. ' [' .. model.id .. ']'
              end,
            }, function(model)
              if not model or not still_here() then
                return
              end

              local function apply_selection(variant)
                if not still_here() then
                  return
                end
                local model_ref = { providerID = model.providerID, id = model.id }
                if variant then
                  model_ref.variant = variant.id
                end
                if change then
                  data.server
                    :request('/api/session/' .. target.id, 'GET')
                    :next(function(response)
                      local session = response and response.data
                      if
                        not session
                        or not session.location
                        or session.location.directory ~= directory
                        or (session.time and session.time.archived)
                        or not still_here()
                      then
                        return Promise.reject 'Selected OpenCode session is unavailable; settings not applied'
                      end
                      return data.server:request('/api/session/' .. target.id .. '/agent', 'POST', { agent = agent.id })
                    end)
                    :next(function()
                      return data.server:request('/api/session/' .. target.id .. '/model', 'POST', { model = model_ref })
                    end)
                    :next(function()
                      return data.server:request('/api/session/' .. target.id, 'GET')
                    end)
                    :next(function(response)
                      local session = response and response.data
                      local applied = session and session.model
                      if
                        not session
                        or not session.location
                        or session.location.directory ~= directory
                        or session.agent ~= agent.id
                        or not applied
                        or applied.providerID ~= model_ref.providerID
                        or applied.id ~= model_ref.id
                        or applied.variant ~= model_ref.variant
                        or not still_here()
                      then
                        return Promise.reject 'OpenCode did not retain the selected agent and model'
                      end
                      select_session(session, directory)
                      vim.notify('OpenCode agent: ' .. session.agent .. ' · model: ' .. model_name(session.model), vim.log.levels.INFO)
                    end)
                    :catch(function(err)
                      -- An agent switch can succeed before a model switch fails; refresh
                      -- the indicator rather than showing the old agent in that case.
                      data.server
                        :request('/api/session/' .. target.id, 'GET')
                        :next(function(response)
                          local session = response and response.data
                          if session and session.location and session.location.directory == directory and still_here() then
                            select_session(session, directory)
                          end
                        end)
                        :catch(function() end)
                      vim.notify('Could not change OpenCode session settings: ' .. tostring(err), vim.log.levels.ERROR)
                    end)
                else
                  data.server
                    :request('/api/session', 'POST', {
                      location = { directory = directory },
                      agent = agent.id,
                      model = model_ref,
                    })
                    :next(function(response)
                      local session = response and response.data
                      if not session or not session.location or session.location.directory ~= directory or not still_here() then
                        return Promise.reject 'OpenCode did not create a session in the current directory'
                      end
                      select_session(session, directory)
                      require('opencode').ask '@this: '
                    end)
                    :catch(function(err)
                      vim.notify('Could not create OpenCode session: ' .. tostring(err), vim.log.levels.ERROR)
                    end)
                end
              end

              if not model.variants or #model.variants == 0 then
                apply_selection()
              else
                local default_variant = { id = 'default', name = 'Default' }
                local variants = { default_variant }
                vim.list_extend(variants, model.variants)
                local positions = {}
                for index, choice in ipairs(variants) do
                  positions[choice] = index
                end
                local ranks = recent_variants[model.providerID .. '/' .. model.id] or {}
                table.sort(variants, function(a, b)
                  local current_model = data.current and data.current.model
                  local current_variant = current_model
                    and current_model.providerID == model.providerID
                    and current_model.id == model.id
                    and (current_model.variant or '')
                  local a_id = a == default_variant and '' or a.id
                  local b_id = b == default_variant and '' or b.id
                  local a_rank = current_variant and current_variant == a_id and 0 or ranks[a_id] or math.huge
                  local b_rank = current_variant and current_variant == b_id and 0 or ranks[b_id] or math.huge
                  if a_rank ~= b_rank then
                    return a_rank < b_rank
                  end
                  return positions[a] < positions[b]
                end)
                vim.ui.select(variants, {
                  prompt = change and 'Change OpenCode session — variant:' or 'New OpenCode session — variant:',
                  format_item = function(variant)
                    return variant.name or variant.id
                  end,
                }, function(variant)
                  if variant then
                    if variant == default_variant then
                      apply_selection()
                    else
                      apply_selection(variant)
                    end
                  end
                end)
              end
            end)
          end)
        end)
        :catch(function(err)
          vim.notify('Could not load OpenCode session settings: ' .. tostring(err), vim.log.levels.ERROR)
        end)
    end

    vim.api.nvim_create_user_command('OpencodeAskNew', function()
      choose_session_settings(false)
    end, { desc = 'Create and ask in a new OpenCode session' })

    vim.api.nvim_create_user_command('OpencodeSessionChange', function()
      choose_session_settings(true)
    end, { desc = 'Change agent and model for selected OpenCode session' })

    vim.api.nvim_create_user_command('OpencodeSessionSelect', function()
      local directory = vim.fn.getcwd()
      require('opencode.server.discovery')
        .get()
        :next(function(connected)
          return connected:get_sessions()
        end)
        :next(function(sessions)
          local items = {}
          for _, session in ipairs(sessions) do
            if not (session.time and session.time.archived) then
              table.insert(items, session)
            end
          end
          if #items == 0 then
            vim.notify('No OpenCode sessions for ' .. directory, vim.log.levels.WARN)
            return
          end

          vim.ui.select(items, {
            prompt = 'Select OpenCode session:',
            format_item = function(session)
              return string.format('%s [%s]', session.title or 'Untitled', session.id)
            end,
          }, function(session)
            if session and vim.fn.getcwd() == directory then
              select_session(session, directory)
            end
          end)
        end)
        :catch(function(err)
          vim.notify('Could not list OpenCode sessions: ' .. tostring(err), vim.log.levels.ERROR)
        end)
    end, { desc = 'Select OpenCode session for current directory' })
  end,
}
