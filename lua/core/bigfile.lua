local M = {}

function M.is_large(bytes, lines)
    return bytes > 2 * 1024 * 1024 or lines > 40000 or bytes > lines * 1000
end

function M.setup()
    -- Register before Neovim's filetypedetect group. :setfiletype keeps
    -- expensive ftplugins and LSP clients from ever starting for this file.
    local group = vim.api.nvim_create_augroup("BigFile", { clear = true })
    vim.api.nvim_create_autocmd({ "BufReadPost", "StdinReadPost" }, {
        group = group,
        callback = function(ev)
            if vim.bo[ev.buf].buftype ~= "" then
                return
            end
            local lines = vim.api.nvim_buf_line_count(ev.buf)
            local bytes = vim.api.nvim_buf_get_offset(ev.buf, lines)
            if M.is_large(bytes, lines) then
                vim.b[ev.buf].bigfile_ft = vim.filetype.match({ filename = ev.file, buf = ev.buf })
                vim.cmd.setfiletype("bigfile")
            end
        end,
    })
    vim.api.nvim_create_autocmd("BufWinEnter", {
        group = group,
        callback = function(ev)
            if vim.bo[ev.buf].filetype == "bigfile" then
                vim.wo[ev.win][0].wrap = false
            end
        end,
    })
end

return M
