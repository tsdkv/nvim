local M = {}

function M.ensure_setup()
    local load = require("core.load")
    load.ensure("plugins.telescope.setup")
    return load.loaded("plugins.telescope.setup")
end

local function cool_buffers()
    if not M.ensure_setup() then
        return
    end
    local opts = {
        previewer = false,
        sort_mru = false,
        sort_lastused = false,
        show_bufnr = false,
        ignore_current_buffer = true,
        prompt_title = false,
        results_title = false,
        layout_config = {
            width = 0.55,
            height = 0.35,
        },
        initial_mode = "insert",
    }

    opts.attach_mappings = function(prompt_bufnr, map)
        local actions = require("telescope.actions")
        local action_state = require("telescope.actions.state")

        map("n", "d", actions.delete_buffer)
        map("i", "<C-d>", actions.delete_buffer)

        -- Automatically open the buffer if it is the only match remaining
        vim.api.nvim_buf_attach(prompt_bufnr, false, {
            on_lines = function()
                vim.schedule(function()
                    if not vim.api.nvim_buf_is_valid(prompt_bufnr) then
                        return
                    end
                    local picker = action_state.get_current_picker(prompt_bufnr)
                    if picker then
                        local prompt = picker:_get_prompt()
                        if #prompt > 0 and picker.manager:num_results() == 1 then
                            actions.select_default(prompt_bufnr)
                        end
                    end
                end)
            end,
        })

        return true
    end

    require("telescope.builtin").buffers(require("telescope.themes").get_dropdown(opts))
end

local function run_builtin(name)
    return function()
        if M.ensure_setup() then
            require("telescope.builtin")[name]()
        end
    end
end

local function worktrees(action)
    return function(opts)
        if M.ensure_setup() then
            local picker = require("plugins.telescope.worktrees")
            if action == "switch" then
                return picker.switch()
            end
            picker.changes(action, opts and opts.fargs[1])
        end
    end
end

function M.setup()
    vim.api.nvim_create_user_command("WorktreeReview", worktrees("review"), {
        nargs = "?",
        desc = "Review changes on disk against the merge base with a Git ref",
    })
end

M.keymap = {
    { "<leader>aw", worktrees("switch"), desc = "Open worktree in new tab" },
    { "<leader>ar", worktrees("review"), desc = "Review worktree diffs" },
    { "<leader>af", worktrees("files"), desc = "Open changed file" },
    { "<leader>ad", worktrees("diff"), desc = "Diff current file on disk" },
    { "<leader>f<cr>", run_builtin("resume"), desc = "Resume last search" },
    { "<leader>ff", run_builtin("find_files"), desc = "Find files" },
    { "<leader>fg", run_builtin("live_grep"), desc = "Live grep" },
    { "<leader>fb", cool_buffers, desc = "Buffers" },
    { "<leader>fo", run_builtin("oldfiles"), desc = "Recent files" },
    {
        "<leader>fm",
        function()
            vim.cmd("Telescope bookmarks list")
        end,
        desc = "Bookmarks",
    },
    { "<leader>fs", run_builtin("lsp_document_symbols"), desc = "Document symbols" },
    { "<leader>fS", run_builtin("lsp_workspace_symbols"), desc = "Workspace symbols" },
    { "<leader>fr", run_builtin("lsp_references"), desc = "LSP references" },
    { "<leader>fh", run_builtin("help_tags"), desc = "Help tags" },
    { "<leader>fk", run_builtin("keymaps"), desc = "Keymaps" },
    { "<leader>fc", run_builtin("commands"), desc = "Commands" },
    { "<leader>fd", run_builtin("diagnostics"), desc = "Diagnostics" },
    { "<leader>fw", run_builtin("grep_string"), desc = "Grep word under cursor" },
    { "<leader>gs", run_builtin("git_status"), desc = "Git status" },
    { "<leader>gc", run_builtin("git_commits"), desc = "Git commits" },
}

return M
