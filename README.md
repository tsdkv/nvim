# nvim

Personal configuration for **Neovim 0.13+**. Both leader keys are Space.

## Install

Install Git, curl, tar, unzip, make, a C compiler and ripgrep. Use a
[Nerd Font](https://www.nerdfonts.com/) for icons. Optional tools include
`lazygit` for `<leader>gg`, Go for Go development, Node.js and npm for
Prettier, and Cargo with rustfmt for Rust.

```sh
git clone https://github.com/tsdkv/nvim ~/.config/nvim
nvim
```

On the first start, confirm the `vim.pack` installation. Wait for the native
FZF build, Mason tools and Tree-sitter parsers to finish installing. Reopen
any files that were opened before their server or parser was available.

## Updates

| Command | Purpose |
| --- | --- |
| `:packupdate` | Review plugin updates. Commit the resulting `nvim-pack-lock.json` to share the selected revisions. |
| `:packupdate ++lockfile` | Sync installed plugins after pulling a new lockfile. |
| `:Mason` | Inspect installed language servers, formatters and CLI tools. |
| `:MasonToolsInstall` | Check for missing tools. The installer limits checks to once every 24 hours, including this command. |
| `:MasonInstall tree-sitter-cli` | Install a missing tool immediately. Tree-sitter needs CLI 0.26.1 or newer. |
| `:TSUpdate` | Update parsers manually. Updating nvim-treesitter also triggers this automatically. |

Restart Neovim after updating plugins. Use `:checkhealth vim.pack` and
`:checkhealth vim.lsp` to investigate installation or server issues.

## Startup and diagnostics

- `init.lua` enables Neovim's experimental Lua bytecode cache and registers
  large-file detection before regular filetype handlers.
- `lua/plugins/init.lua` registers packages and schedules their setup through
  `lua/core/load/`. Mason sets up the tool path before the first file opens.
  Deferred tasks run one per event-loop tick after `VimEnter`.
- `lua/core/keymap.lua` registers native mappings and passes group labels to
  which-key. Some mappings and commands run plugin setup on first use.
- `plugin/` contains global options, mappings, commands and autocmds.
  `after/ftplugin/` holds filetype overrides. `after/plugin/telescope.lua`
  hooks the picker command and its completion after Telescope registers it.
- `lsp/` contains native server configs. Shared LSP behavior lives in
  `lua/plugins/lsp/` and Go-specific helpers in `lua/lang/go/`.

`:LoadTrace` shows registrations, actual triggers and errors. `:LoadTrace!`
sorts by **Self**, the time spent outside nested loader calls. **Total**
includes those calls. The two milestones measure elapsed time from the start
of `core.load` to `VimEnter` and to the end of the initial queue. External
processes such as language servers may still be starting. Press `q` to close.

## Saving and large files

`<leader>w` saves normally. Go runs goimports and gofumpt asynchronously
after saving. `<leader>W` skips Conform for one write while keeping other
save hooks active. `<leader>lf` formats the document or selection explicitly.

Files over 2 MiB, over 40,000 lines, or averaging over 1,000 bytes per line
open with `filetype=bigfile`. This skips automatic formatting, LSP startup,
Tree-sitter, Git signs, TODO highlighting and line wrapping. Manual formatting
uses the detected type in `b:bigfile_ft`. To enable regular filetype handlers
for the current buffer, run e.g. `:setlocal filetype=go`. Use `:setlocal wrap`
to restore wrapping separately.

## LSP workspaces

Go captures the working directory when you first open a Go file. Use `:cd`
beforehand to focus diagnostics on a service directory, or start at the
`go.mod` or `go.work` root for the full workspace. Later directory changes
keep the selected root. Files outside it and files in nested modules use
normal root detection. Each gopls client uses its module's local import
prefix. In a `go.work` workspace, goimports handles grouping per file.

In a Go buffer, `<leader>lgs` switches from the default Staticcheck subset
to full checks and then toggles them off or on. `<leader>lgt` adds struct
tags and `<leader>lgT` clears them. Both work on unsaved text and skip stale
results if the source buffer changes while the tool runs.

Rust crates in a Cargo workspace share a rust-analyzer client. Saves run
`cargo check`. Run `cargo clippy` for additional lints. Crate actions under
`<leader>rc` are local to `Cargo.toml`. Use `<leader>lR` to restart the
clients attached to the current buffer.

## Tests

After installing the plugins and parsers, run `make test` from the checkout
root with `nvim` on your PATH. Each Plenary process prints the path of the
loader it tests. Run `stylua --check .` to check Lua formatting.
