return {
  'stevearc/oil.nvim',
  opts = {
    watch_for_changes = true,
    skip_confirm_for_simple_edits = true,
    prompt_save_on_select_new_entry = false,
  },
  dependencies = { { "nvim-mini/mini.icons", opts = {} } },
  lazy = false,
}
