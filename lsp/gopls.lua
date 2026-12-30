local markers = { "go.work", "go.mod" }
local scopes = {}

local function root_dir(buf, on_dir)
    local file = vim.fn.resolve(vim.api.nvim_buf_get_name(buf))
    -- An empty .git directory inside a service is not a repository boundary.
    local git_dir = vim.fs.root(file, ".git/HEAD")
    local repo = git_dir and vim.fs.dirname(git_dir)
    local project = vim.fs.root(file, { markers })
    if repo and (not project or not vim.fs.relpath(repo, project)) then
        return on_dir(repo)
    end
    -- Keep the initial service directory for each Go project.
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
    local workspace = vim.fs.root(file, "go.work")
    if workspace and (not repo or vim.fs.relpath(repo, workspace)) then
        return on_dir(workspace)
    end
    on_dir(project)
end

local function before_init(_, config)
    local root = config.root_dir
    -- A go.work client may serve unrelated modules. Let goimports group per file.
    if not root or vim.uv.fs_stat(root .. "/go.work") then
        return
    end
    local settings = config.settings.gopls
    if not vim.uv.fs_stat(root .. "/go.mod") then
        if vim.uv.fs_stat(root .. "/.git/HEAD") then
            return -- Standalone repository with no module of its own.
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
