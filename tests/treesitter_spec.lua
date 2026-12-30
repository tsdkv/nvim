local api = vim.api
vim.lsp.enable("lua_ls", false)

describe("Tree-sitter setup", function()
    local buf

    before_each(function()
        buf = api.nvim_create_buf(true, false)
        api.nvim_set_current_buf(buf)
    end)

    after_each(function()
        api.nvim_buf_delete(buf, { force = true })
    end)

    it("leaves existing folding and indentation alone without a parser", function()
        vim.wo[0][0].foldmethod = "marker"
        vim.bo[buf].indentexpr = "0"
        vim.bo[buf].filetype = "no_such_parser"
        assert.are.equal("marker", vim.wo.foldmethod)
        assert.are.equal("0", vim.bo[buf].indentexpr)
    end)

    it("restores window folds without replaying FileType on session restore", function()
        vim.bo[buf].filetype = "lua"
        local count = 0
        api.nvim_create_autocmd("FileType", {
            buf = buf,
            callback = function()
                count = count + 1
            end,
        })
        vim.wo[0][0].foldexpr = "0"
        api.nvim_exec_autocmds("SessionLoadPost", {})
        vim.wait(15)
        assert.are.equal(0, count)
        assert.are.equal(vim.treesitter.foldexpr, vim.wo.foldexpr)
    end)
end)
