# AGENTS.md

This guide is for coding agents working in this Neovim Lua config.
Follow these conventions unless a user request explicitly overrides them.

## Project Snapshot

- Runtime: Neovim config written in Lua.
- Entry point: `init.lua`.
- Main config modules: `lua/config/*.lua`.
- Plugin specs: `lua/plugins/**/*.lua`.
- Formatter config: `.stylua.toml`.
- CI signal: `.github/workflows/stylua.yml` (Stylua check).
- Helper script: `dependency.sh` installs external tools.

## Source Layout

- `init.lua`: loads options, keymaps, autocmds, and lazy setup.
- `lua/config/options.lua`: core editor options and globals.
- `lua/config/keymaps.lua`: global non-LSP and AI keymaps.
- `lua/config/autocmd.lua`: autocommands and LSP-attach keymaps.
- `lua/config/lazy.lua`: lazy.nvim bootstrap and plugin spec imports.
- `lua/plugins/lsp/*.lua`: LSP, completion, diagnostics plugin specs.
- `lua/plugins/treesitter/*.lua`: Treesitter plugin specs.
- `lua/plugins/ai/*.lua`: AI plugin integration.

OpenCode: `<leader>as` selects a root session for Neovim's current directory; `<leader>aa` asks that session, with its name shown in the Ask popup and its name/agent in lualine. Ask logs the agent and full model, saves all modified file buffers before opening the popup and again before sending, and refuses to send if saving fails. `<leader>an` / `:OpencodeAskNew` queries primary agents and enabled models, orders its agent/model/variant pickers by recent sessions in the current directory, creates a session with the chosen values, and opens Ask. `<leader>ac` / `:OpencodeSessionChange` uses the same pickers to switch the selected session's agent/model/variant, keeping its current choices first. No session is implicitly selected. Ask verifies the session's agent and model before sending; the large model catalog is fetched asynchronously outside the plugin's response parser.

## Build / Lint / Test Commands

There is no compile/build step in this repo in the traditional sense.
Use validation + formatting + headless startup checks instead.

### Setup

- Install dependencies (macOS/Linux):
  - `bash dependency.sh`
- This script installs tools like `git`, `tree-sitter`, `lua-language-server`, and others.
- `resolve.nvim` conflict diff previews also require the `delta` binary (`brew install git-delta` on macOS).

### Lint / Formatting

- Check formatting (CI-equivalent):
  - `stylua --check .`
- Auto-format all Lua files:
  - `stylua .`
- Optional: format specific files only:
  - `stylua lua/config/keymaps.lua lua/config/autocmd.lua`

### Runtime Validation (smoke checks)

- Start Neovim headless and quit (basic syntax/runtime sanity):
  - `nvim --headless "+qa"`
- Startup with plugin bootstrap path enabled by config (useful after plugin edits):
  - `nvim --headless "+Lazy! sync" "+qa"`

### Tests

- Current status: no dedicated test suite or test directory is present.
- There is no canonical `test` command checked into this repo today.

If you add tests, prefer one of these conventions:

- Full test run (Plenary/Busted style):
  - `nvim --headless -c "PlenaryBustedDirectory tests/ { minimal_init = 'init.lua' }" -c "qa"`
- Run a single test file:
  - `nvim --headless -c "PlenaryBustedFile tests/some_feature_spec.lua" -c "qa"`
- Run tests matching a pattern (Lua + busted CLI, if adopted):
  - `busted --pattern "feature_name" tests`

When introducing tests, add/update this section with the exact supported command.

## Code Style Rules

These rules are based on existing files and `.stylua.toml`.

### Formatting (enforced)

- Use 2 spaces for indentation.
- Use Unix line endings.
- Keep line width within 160 characters when practical.
- Let Stylua decide quote normalization (`AutoPreferSingle`).
- Omit call parentheses when supported by Stylua config (`call_parentheses = None`).
- Run `stylua .` after meaningful edits.

### Imports / Requires

- Use `require('module.path')` for modules.
- Prefer localizing imports used multiple times:
  - `local builtin = require('telescope.builtin')`
- Keep `require` close to usage when lazy-loading or when only needed in a callback.
- Avoid global mutable module references; store in `local` variables.

### Module Structure

- Config modules should execute side effects and return nothing.
- Plugin spec modules should `return { ... }` tables.
- Keep one logical concern per file (options, keymaps, plugin, etc.).
- Group related keymaps/autocmds with small local helper functions.

### Naming Conventions

- Local variables/functions: `snake_case`.
- Descriptive verbs for actions (`set_opencode_keymaps`, `toggle_opencode_tmux_split`).
- Keep keymap descriptions concise and action-oriented.
- File names: lowercase; use existing folder conventions (`lsp/`, `ai/`, `treesitter/`).

### Types / Annotations

- Use EmmyLua annotations where helpful for editor/LSP assistance.
- Existing examples use:
  - `---@type ...`
  - `---@module ...`
- Add type annotations for non-obvious plugin option tables or public helper APIs.

### Error Handling

- Fail fast on non-recoverable setup failures using `error(...)`.
- Guard optional behavior with `pcall(...)` when dependency availability is uncertain.
- Validate external state before mutating (example: check provider exists before toggling options).
- Prefer `vim.notify(..., vim.log.levels.WARN/INFO/ERROR)` for user-visible runtime feedback.

### Keymaps / Autocmds

- Always provide `desc` for keymaps to support discoverability tools.
- Use buffer-local mappings in LSP attach callbacks when behavior is language-buffer specific.
- Use named augroups for related autocommands and clear them when appropriate.
- Keep side effects predictable in callbacks; avoid expensive work on high-frequency events.

### Plugin Configuration

- Keep plugin declarations declarative (`event`, `dependencies`, `opts`, `config`).
- Prefer `opts` for static configuration; use `config` for dynamic setup logic.
- Use conditional plugin features only when requirements are available (e.g., executable checks).
- Minimize startup impact; defer heavy setup behind lazy events.

## Agent Workflow Expectations

- Before edits, inspect nearby modules for local conventions.
- Make focused changes; avoid opportunistic refactors unless requested.
- Preserve existing behavior unless task explicitly requires behavior changes.
- Run `stylua .` (or targeted file formatting) after edits.
- Run at least one runtime sanity check (`nvim --headless "+qa"`) after structural changes.
- If adding new commands/workflows, document them in this file.

## Cursor / Copilot Rules

Checked locations:

- `.cursor/rules/`
- `.cursorrules`
- `.github/copilot-instructions.md`

Current status: no Cursor or Copilot rule files were found in this repository.
If these files are added later, agents should treat them as higher-priority constraints and update this section.

## Safe Change Boundaries

- Do not commit or rewrite unrelated user changes.
- Do not delete or rename key config modules unless explicitly requested.
- Keep default keybinding behavior stable unless task specifically targets keymaps.
- For external tool assumptions (`opencode`, LSP binaries), prefer graceful checks and warnings.
