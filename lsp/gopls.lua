local worktree = require("core.worktree")
local markers = { "go.work", "go.mod" }
local scopes = {}

local function root_dir(buf, on_dir)
    local file = vim.fn.resolve(vim.api.nvim_buf_get_name(buf))
    local repo = worktree.root(file)
    local project = vim.fs.root(file, { markers })
    if repo and (not project or not vim.fs.relpath(repo, project)) then
        return on_dir(repo)
    end
    -- Each checkout has distinct absolute module paths. Keep the first
    -- selection for each project even after changing tabs or directories.
    if project then
        local cwd = vim.fn.resolve(vim.fn.getcwd())
        if not scopes[project] and vim.fs.relpath(project, cwd) and vim.fs.relpath(cwd, file) then
            scopes[project] = cwd
        end
        local scope = scopes[project]
        if scope and vim.fs.relpath(scope, file) then
            return on_dir(scope)
        end
    end
    -- Prefer an enclosing go.work, but never a module in a parent checkout.
    local root = vim.fs.root(file, markers)
    if root and repo and not vim.fs.relpath(repo, root) then
        root = project
    end
    on_dir(root)
end

local function before_init(_, config)
    local root = config.root_dir
    -- A go.work client may serve unrelated modules. Let goimports group per file.
    if not root or vim.uv.fs_stat(root .. "/go.work") then
        return
    end
    local settings = config.settings.gopls
    if not vim.uv.fs_stat(root .. "/go.mod") then
        if root == worktree.root(root) then
            return -- Standalone checkout with no module of its own.
        end
        settings.expandWorkspaceToModule = false
    end
    settings["local"] = require("lang.go.module").module_path(root) or ""
end

return {
    cmd = { "gopls" },
    filetypes = { "go", "gomod", "gowork", "gotmpl" },
    root_dir = root_dir,
    before_init = before_init,
    flags = { debounce_text_changes = 300 },
    settings = require("lang.go.settings"),
    on_attach = function(_, bufnr)
        local commands = require("lang.go.commands")
        local tools = require("lang.go.tools")
        require("core.keymap")({
            { "<leader>lg", group = "Go Tools" },
            { "<leader>lge", tools.iferr, desc = "iferr: generate error block" },
            { "<leader>lgi", tools.impl, desc = "Generate interface stubs (impl)" },
            { "<leader>lgs", commands.toggle_staticcheck, desc = "Toggle staticcheck" },
            { "<leader>lgc", commands.gc_details, desc = "Toggle gc details (escape/inline analysis)" },
            {
                "<leader>lgt",
                function()
                    tools.modify_tags(false)
                end,
                desc = "Add Struct Tags",
            },
            {
                "<leader>lgT",
                function()
                    tools.modify_tags(true)
                end,
                desc = "Clear Struct Tags",
            },
        }, bufnr)
    end,
}
