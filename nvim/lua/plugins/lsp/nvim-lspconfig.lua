-- TODO: python, lua_ls, go, c/cpp, rust, javascript, typescript, java (custom)

-- the lspconfig list -> :h lspconfig-all
-- https://github.com/neovim/nvim-lspconfig/blob/master/doc/configs.md
-- note: you can't use dashes "-"
local mason_servers = {
  "lua_ls", -- lua
  "ty", -- python
  "jdtls", -- java
  "clangd", -- c/cpp
  "ts_ls", -- typescript/javascript
  "rust_analyzer", -- rust
  "gopls", -- go
  "kotlin_lsp", -- kotlin
}

-- exclude jdtls from being ran here, there is a config that sets up java elsewhere.
local run_lang_servers = vim.tbl_filter(function(server)
  return server ~= "jdtls"
end, mason_servers)

return {
  {
    "neovim/nvim-lspconfig",
    dependencies = {
      { {"mason-org/mason.nvim", dependencies = {"mason-org/mason-lspconfig.nvim"} } },
      { "saghen/blink.cmp"},
      { "j-hui/fidget.nvim", opts = {}},
      { "mfussenegger/nvim-jdtls" },
    },

    opts = { diagnostics = { virtual_text = false } },

    config = function()
      require("mason").setup()
      require("mason-lspconfig").setup({ ensure_installed = mason_servers }) --auto install language servers if not done so.

      -- lua

      vim.lsp.config("lua_ls", {
        cmd = { "lua-language-server" },
        filetypes = { "lua" },
        root_markers = { ".luarc.json", ".luarc.jsonc", ".git" },
        settings = {
          Lua = {
            diagnostics = { globals = { "vim" } },
          },
        },
      })

      -- python

      vim.lsp.config("ty", {
        cmd = { "ty", "server" },
        filetypes = { "python" },
        root_markers = { "pyproject.toml", "setup.py", "setup.cfg", "requirements.txt", "Pipfile", ".git" },
        settings = {}
      })

      -- java
      -- It is not explicitly started here. it is in it's own folder: ftplugin

      vim.lsp.enable(run_lang_servers)
    end,
  },
}
