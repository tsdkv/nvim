vim.api.nvim_create_user_command("LoadTrace", function()
    require("core.load.trace").show()
end, { desc = "Show configuration loader trace log" })
