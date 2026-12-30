local load = require("core.load")
local telescope = require("plugins.telescope")

describe("Telescope activation", function()
    local original, notify

    before_each(function()
        original, notify = package.loaded.telescope, vim.notify
        vim.notify = function() end
    end)

    after_each(function()
        package.loaded.telescope, vim.notify = original, notify
    end)

    it("retries setup and keeps other extensions when fzf is missing", function()
        local extensions = {}
        local attempts = 0
        package.loaded.telescope = {
            setup = function()
                attempts = attempts + 1
                if attempts == 1 then
                    error("not ready")
                end
            end,
            load_extension = function(name)
                if name == "fzf" then
                    error("still building")
                end
                table.insert(extensions, name)
            end,
        }
        vim.api.nvim_exec_autocmds("CmdlineEnter", { pattern = ":" })
        assert.is_false(load.loaded("plugins.telescope.setup"))
        assert.is_false(telescope.ensure_setup())
        assert.is_true(telescope.ensure_setup())
        assert.is_true(telescope.ensure_setup())
        assert.are.equal(2, attempts)
        assert.are.same({ "bookmarks", "ui-select" }, extensions)
    end)
end)
