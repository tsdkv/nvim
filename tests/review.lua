-- This process must enter Review before init.lua registers its first handlers.
local load = require("core.load")
local api = vim.api
local buf = api.nvim_get_current_buf()
assert(vim.g.review_mode)
for _, name in ipairs({ "lua_ls", "gopls", "rust_analyzer" }) do
    assert(not vim.lsp.is_enabled(name))
end
api.nvim_exec_autocmds("BufRead", { pattern = "Cargo.toml" })
assert(not load.loaded("plugins.crates"))
for _, entry in ipairs(load.get_trace()) do
    assert(entry.target ~= "plugins.persistence")
end

load.ensure("plugins.neo-tree")
local tree = require("neo-tree").ensure_config()
assert(tree.git_status_scope_to_path and not tree.enable_git_status)
assert(not tree.filesystem.use_libuv_file_watcher and not tree.enable_refresh_on_write)
assert(not tree.filesystem.filtered_items.hide_gitignored)

local format
package.loaded.conform = {
    setup = function(opts)
        format = opts
    end,
}
load.ensure("plugins.conform")
vim.bo[buf].filetype = "lua"
assert(not format.format_on_save(buf))
vim.bo[buf].filetype = "go"
assert(not format.format_after_save(buf))

local started = {}
vim.lsp.start = function(config, opts)
    table.insert(started, { config.name, opts.bufnr })
end
vim.cmd.ReviewLsp()
assert(vim.deep_equal(started, { { "gopls", buf } }))
assert(not vim.lsp.is_enabled("gopls"))
