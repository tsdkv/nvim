local M = {}

local terminals = {}
local function toggle_lazygit()
    local dir = require("core.worktree").current() or vim.fn.getcwd()
    if not terminals[dir] then
        require("core.load").ensure("plugins.toggleterm")
        terminals[dir] = require("toggleterm.terminal").Terminal:new({
            cmd = "lazygit",
            dir = dir,
            direction = "float",
            float_opts = { border = "rounded" },
        })
    end
    terminals[dir]:toggle()
end

M.keymap = {
    { "<leader>gg", toggle_lazygit, desc = "LazyGit" },
    {
        "<leader>gb",
        function()
            require("gitsigns").toggle_current_line_blame()
        end,
        desc = "Toggle current line blame",
    },
    {
        "]h",
        function()
            require("gitsigns").nav_hunk("next")
        end,
        desc = "Next hunk",
    },
    {
        "[h",
        function()
            require("gitsigns").nav_hunk("prev")
        end,
        desc = "Prev hunk",
    },
    {
        "<leader>gp",
        function()
            require("gitsigns").preview_hunk()
        end,
        desc = "Preview hunk (floating window)",
    },
    {
        "<leader>gP",
        function()
            require("gitsigns").preview_hunk_inline()
        end,
        desc = "Preview hunk (inline)",
    },
    {
        "<leader>gr",
        function()
            require("gitsigns").reset_hunk()
        end,
        desc = "Reset hunk",
    },
    {
        "ih",
        function()
            require("gitsigns").select_hunk()
        end,
        mode = { "o", "x" },
        desc = "Select hunk",
    },
}

function M.setup()
    vim.cmd.packadd({ "gitsigns.nvim", bang = true })
    require("gitsigns").setup({
        on_attach = function(buf)
            return vim.bo[buf].filetype ~= "bigfile"
        end,
        preview_config = { border = "rounded" },
    })
end

return M
