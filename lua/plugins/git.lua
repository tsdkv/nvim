local M = {}

local lazygit = nil
local function toggle_lazygit()
    if not lazygit then
        require("core.load").ensure("plugins.toggleterm")
        lazygit = require("toggleterm.terminal").Terminal:new({
            cmd = "lazygit",
            direction = "float",
            float_opts = { border = "rounded" },
        })
    end
    lazygit:toggle()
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
