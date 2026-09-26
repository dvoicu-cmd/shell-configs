-- TODO: python, lua_ls, go, c/cpp, rust, javascript, typescript, java (custom), c#

-- the lspconfig list -> :h lspconfig-all
-- https://github.com/neovim/nvim-lspconfig/blob/master/doc/configs.md
-- note: you can't use dashes "-"
local mason_servers = {
  'lua_ls', -- lua
  'ty', -- python
  'jdtls', -- java
  'clangd', -- c/cpp
  --'ts_ls', -- typescript/javascript for typescript 6.x and older
  'tsc', -- typescript/javascript for 7.x and newer
  'rust_analyzer', -- rust
  'gopls', -- go
  'kotlin_lsp', -- kotlin
  'omnisharp', -- c#
  'yamlls', -- yaml
  'angularls', -- angular language server
  'glsl_analyzer', -- OpenGL Shading Language/ GL Shader Language
  'tailwindcss', --tailwindcss framework
  'cssls', -- css langauge server
  'texlab', -- LaTeX
}

-- exclude jdtls from being ran here, there is a config that sets up java elsewhere.
local run_lang_servers = vim.tbl_filter(function(server)
  return server ~= 'jdtls'
end, mason_servers)

return {
  {
    'neovim/nvim-lspconfig',
    dependencies = {
      {
        {
          'mason-org/mason.nvim',
          dependencies = {
            'mason-org/mason-lspconfig.nvim',
            'WhoIsSethDaniel/mason-tool-installer.nvim',
          },
        },
      },
      { 'saghen/blink.cmp' },
      { 'j-hui/fidget.nvim', opts = {} },
      { 'mfussenegger/nvim-jdtls' },
      { 'Hoffs/omnisharp-extended-lsp.nvim' },
    },

    opts = { diagnostics = { virtual_text = false } },

    -- Additional configuration for language servers that mason doesn't handle or that require special setup.
    config = function()
      require('mason').setup()
      require('mason-tool-installer').setup { ensure_installed = { 'latexindent' } }
      require('mason-lspconfig').setup { ensure_installed = mason_servers } --auto install language servers if not done so.

      -- lua

      vim.lsp.config('lua_ls', {
        cmd = { 'lua-language-server' },
        filetypes = { 'lua' },
        root_markers = { '.luarc.json', '.luarc.jsonc', '.git' },
        settings = {
          Lua = {
            diagnostics = { globals = { 'vim' } },
          },
        },
      })

      -- python

      vim.lsp.config('ty', {
        cmd = { 'ty', 'server' },
        filetypes = { 'python' },
        root_markers = { 'pyproject.toml', 'setup.py', 'setup.cfg', 'requirements.txt', 'Pipfile', '.git' },
        settings = {},
      })

      -- javascript/typescript

      -- vim.lsp.config('ts_ls', {
      --   settings = {
      --     javascript = {
      --       implicitProjectConfig = {
      --         checkJs = true,
      --         target = 'ES2022',
      --       },
      --     },
      --   },

      vim.lsp.config('tsc', {
        cmd = { 'tsc', '--lsp', '--stdio' },
        filetypes = { 'javascript', 'javascriptreact', 'typescript', 'typescriptreact' },
        root_markers = { 'tsconfig.json', 'jsconfig.json', 'package.json', '.git' },
      })

      -- LaTeX

      vim.lsp.config('texlab', {
        settings = {
          texlab = {
            build = {
              onSave = false,
              forwardSearchAfter = false,
            },
            latexFormatter = 'latexindent',
            bibtexFormatter = 'texlab',
          },
        },
      })

      -- java
      -- It is not explicitly started here. it is in it's own folder: ftplugin

      -- c#

      local dotnet_cmd = 'dotnet'
      local native_dotnet_10 = vim.fs.joinpath(vim.env.HOME, '.dotnet-arm64-10', 'dotnet')
      local servers_to_enable = vim.deepcopy(run_lang_servers)

      local function resolve_omnisharp_dll()
        local omnisharp_root = vim.fs.joinpath(vim.fn.stdpath 'data', 'mason', 'packages', 'omnisharp')

        for _, path in ipairs {
          vim.fs.joinpath(omnisharp_root, 'OmniSharp.dll'),
          vim.fs.joinpath(omnisharp_root, 'libexec', 'OmniSharp.dll'),
        } do
          if vim.uv.fs_stat(path) then
            return path
          end
        end
      end

      if vim.uv.os_uname().machine == 'arm64' then
        if vim.uv.fs_stat(native_dotnet_10) then
          dotnet_cmd = native_dotnet_10
        elseif vim.uv.fs_stat '/usr/local/share/dotnet/dotnet' then
          dotnet_cmd = '/usr/local/share/dotnet/dotnet'
        end
      end

      local function find_csharp_root(bufnr)
        local path = vim.api.nvim_buf_get_name(bufnr)
        if path == '' then
          return vim.uv.cwd()
        end

        local function has_project_files(dir)
          return #vim.fn.globpath(dir, '*.sln', false, true) > 0 or #vim.fn.globpath(dir, '*.csproj', false, true) > 0
        end

        local start_dir = vim.fs.dirname(path)
        if has_project_files(start_dir) then
          return start_dir
        end

        for dir in vim.fs.parents(start_dir) do
          if vim.uv.fs_stat(vim.fs.joinpath(dir, 'global.json')) or vim.uv.fs_stat(vim.fs.joinpath(dir, 'Directory.Build.props')) or has_project_files(dir) then
            return dir
          end
        end

        return vim.fs.root(bufnr, '.git') or start_dir
      end

      local omnisharp_dll = resolve_omnisharp_dll()
      if omnisharp_dll then
        local omnisharp_extended = require 'omnisharp_extended'

        vim.lsp.config('omnisharp', {
          cmd = {
            dotnet_cmd,
            omnisharp_dll,
            '-z',
            '--hostPID',
            tostring(vim.fn.getpid()),
            'DotNet:enablePackageRestore=false',
            '--encoding',
            'utf-8',
            '--languageserver',
          },
          filetypes = { 'cs', 'vb' },
          root_dir = function(bufnr, on_dir)
            on_dir(find_csharp_root(bufnr))
          end,
          capabilities = {
            workspace = {
              workspaceFolders = false,
            },
          },
          handlers = {
            ['textDocument/definition'] = omnisharp_extended.definition_handler,
            ['textDocument/typeDefinition'] = omnisharp_extended.type_definition_handler,
            ['textDocument/references'] = omnisharp_extended.references_handler,
            ['textDocument/implementation'] = omnisharp_extended.implementation_handler,
          },
          enable_editorconfig_support = true,
          enable_ms_build_load_projects_on_demand = false,
          enable_roslyn_analyzers = true,
          enable_import_completion = true,
          organize_imports_on_format = true,
          settings = {
            FormattingOptions = {
              EnableEditorConfigSupport = true,
              OrganizeImports = true,
            },
            RoslynExtensionsOptions = {
              EnableAnalyzersSupport = true,
              EnableImportCompletion = true,
              EnableDecompilationSupport = true,
              AnalyzeOpenDocumentsOnly = false,
            },
          },
        })
      else
        servers_to_enable = vim.tbl_filter(function(server)
          return server ~= 'omnisharp'
        end, servers_to_enable)

        vim.schedule(function()
          vim.notify('OmniSharp is not installed in Mason yet. Reinstall it and restart Neovim.', vim.log.levels.WARN)
        end)
      end

      vim.lsp.enable(servers_to_enable)
    end,
  },
}
