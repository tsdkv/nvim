-- Wrap the native command after plugin/telescope.lua registers it. Preserve
-- its argument handling and completion without waking Telescope for every ':'.
local command = vim.api.nvim_get_commands({}).Telescope
if command then
    vim.api.nvim_create_user_command("Telescope", function(opts)
        if require("plugins.telescope").ensure_setup() then
            command.callback(opts)
        end
    end, {
        nargs = command.nargs,
        complete = function(...)
            if require("plugins.telescope").ensure_setup() then
                return command.complete(...)
            end
            return {}
        end,
    })
end
