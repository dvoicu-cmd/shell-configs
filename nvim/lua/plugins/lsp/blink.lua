return {
  'saghen/blink.cmp',
  dependencies = {
    'rafamadriz/friendly-snippets',
    -- 'fang2hou/blink-copilot',
  },
  branch = 'main',
  --version = '1.*',
  build = 'cargo build --release', -- you must install rustup on the nightly build to compile the fuzzy alg in rust.
  opts = {
    -- Keybindings for autocompletions
    -- 'default' C-y to accept
    -- 'super-tab' (tab to accept)
    -- 'enter' for enter to accept
    -- 'none' for no mappings
    -- C-space: Open menu or open docs if already open
    -- C-n/C-p or Up/Down: Select next/previous item
    -- C-e: Hide menu
    -- C-k: Toggle signature help (if signature.enabled = true)
    keymap = { preset = 'default' },

    -- font config that keeps popup logos compact
    appearance = {
      nerd_font_variant = 'mono',
    },
    completion = { documentation = { auto_show = true } },

    sources = {
      default = {
        'lsp', -- query lsp for completion
        'path', -- query filesystem for pathing
        'snippets', -- your shorthands (psvm for example)
        'buffer', -- reuse words you previously typed
        -- 'copilot', -- github copilot inline suggestions
      },
      providers = {
        -- copilot = {
        --   name = 'copilot',
        --   module = 'blink-copilot',
        --   score_offset = 100, -- show copilot suggestions at the top
        --   async = true,
        -- },
      },
    },

    -- Use the rust fuzzy implementation
    -- Else, use lua for portability
    fuzzy = { implementation = 'prefer_rust_with_warning' },
  },
  opts_extend = { 'sources.default' },

  -- as of 0.11 a lot of the capabilities settings are setup automatically.
  -- lsps talk to clients and state what they support and what they don't support.
  -- vim.print(vim.lsp.protocol.make_client_capabilities())
  -- You gotta comunicate to the lsp that you have blink and you have more capabilities.
  --
  -- Also how do snippets work?
  -- Come from lsp and from your own plugins (friendly-snippets)
  -- Runs vim.snippet.expand()
}
