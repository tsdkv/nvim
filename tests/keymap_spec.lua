local keymap = require("core.keymap")

describe("Grouped mappings", function()
    it("registers native mappings and scoped group labels separately", function()
        local buf = vim.api.nvim_create_buf(false, true)
        local original = package.loaded["which-key"]
        local groups
        package.loaded["which-key"] = {
            add = function(specs)
                groups = specs
            end,
        }
        keymap({
            mode = "x",
            { "gz", group = "Test" },
            { "gza", "<Nop>", desc = "Test action" },
        }, buf)
        package.loaded["which-key"] = original
        assert.are.same({ { "gz", group = "Test", mode = "x", buffer = buf } }, groups)
        local maps = vim.api.nvim_buf_get_keymap(buf, "x")
        assert.are.equal("gza", maps[1].lhs)
        vim.api.nvim_buf_delete(buf, { force = true })
    end)
end)
