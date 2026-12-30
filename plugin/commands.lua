vim.api.nvim_create_user_command("LoadTrace", function(opts)
    require("core.load.trace").show(opts.bang)
end, { bang = true, desc = "Show loader trace (use ! to sort by self time)" })
