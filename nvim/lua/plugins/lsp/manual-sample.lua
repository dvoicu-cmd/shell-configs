return {}
-- Example manual setup
-- You need to create an autocommand to start up the language server.
-- If you start it too fast then it won't attach to the buffer

-- vim.lsp.buf -> all the built in functions you can map

--vim.api.nvim_create_autocmd("BufEnter", {
--    callback = function()
--        vim.lsp.start({
--            name = "clangd",
--            cmd = {"/Users/dvoicu/clangd/clangd_21.1.8/bin/clangd"},
--            root_dir = vim.fn.getcwd()  -- for setting a default project directory.
--        })
--    end,
--})
