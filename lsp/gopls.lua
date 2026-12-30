local markers = { "go.work", "go.mod", ".git" }
local boundaries = { markers }
local cwd, project

local function root_dir(buf, on_dir)
    -- Capture the working directory on the first Go file. Resolving this
    -- config can happen earlier, for an unrelated filetype or :checkhealth.
    if not cwd then
        cwd = vim.fn.resolve(vim.fn.getcwd())
        project = vim.fs.root(cwd, boundaries)
        if project and not (vim.uv.fs_stat(project .. "/go.mod") or vim.uv.fs_stat(project .. "/go.work")) then
            project = nil
        end
    end
    local file = vim.fn.resolve(vim.api.nvim_buf_get_name(buf))
    if project and vim.fs.relpath(cwd, file) and vim.fs.root(file, boundaries) == project then
        on_dir(cwd)
    else
        on_dir(vim.fs.root(buf, markers))
    end
end

local function before_init(_, config)
    local root = config.root_dir
    if not root then
        return
    end
    local settings = config.settings.gopls
    if root == cwd and project and cwd ~= project then
        settings.expandWorkspaceToModule = false
    end
    -- A go.work client may serve unrelated modules. Per-file grouping
    -- remains with goimports in that case.
    if not vim.uv.fs_stat(root .. "/go.work") then
        settings["local"] = require("lang.go.module").module_path(root) or ""
    end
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
