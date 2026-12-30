local api = vim.api
local config = require("plugins.conform")

-- FileType changes here exercise the formatter without spawning real servers.
vim.lsp.enable({ "lua_ls", "gopls" }, false)

describe("Write without formatting", function()
    local buf, path, previous

    before_each(function()
        buf = api.nvim_create_buf(true, false)
        api.nvim_set_current_buf(buf)
        path = vim.fn.tempname()
        previous = package.loaded.conform
    end)

    after_each(function()
        package.loaded.conform = previous
        api.nvim_buf_delete(buf, { force = true })
        vim.fn.delete(path)
    end)

    it("keeps the save events and suppresses both formatting paths for one write", function()
        local opts
        package.loaded.conform = {
            setup = function(o)
                opts = o
            end,
        }
        config.setup()
        api.nvim_buf_set_name(buf, path)
        local events = {}
        api.nvim_create_autocmd({ "BufWritePre", "BufWritePost" }, {
            buf = buf,
            callback = function(ev)
                table.insert(events, ev.event)
                assert.is_nil(opts.format_on_save(buf))
                assert.is_nil(opts.format_after_save(buf))
            end,
        })
        vim.bo[buf].filetype = "lua"
        assert.is_table(opts.format_on_save(buf))
        config.write_without_format()
        assert.is_nil(vim.b[buf].disable_autoformat)
        vim.bo[buf].filetype = "go"
        config.write_without_format()
        assert.is_table(opts.format_after_save(buf))
        assert.are.same({ "BufWritePre", "BufWritePost", "BufWritePre", "BufWritePost" }, events)
    end)

    it("restores the previous option even if writing fails", function()
        vim.b[buf].disable_autoformat = false
        assert.has_error(config.write_without_format)
        assert.is_false(vim.b[buf].disable_autoformat)
    end)
end)
