local M = {}

function M.setup()
    vim.diagnostic.config({
        signs = true,
        underline = true,
        update_in_insert = false,
        severity_sort = true,
        virtual_text = { prefix = "●", spacing = 4 },
        float = { border = "rounded", source = true, header = "", prefix = "" },
    })

    vim.api.nvim_create_autocmd("LspAttach", {
        group = vim.api.nvim_create_augroup("UserLspAttach", { clear = true }),
        callback = function(ev)
            local client = vim.lsp.get_client_by_id(ev.data.client_id)
            if client then
                require("plugins.lsp.attach").on_attach(client, ev.buf)
            end
        end,
    })

    -- Neovim loads lsp/<name>.lua and starts clients for matching buffers.
    -- blink.cmp registers completion capabilities in its plugin script.
    vim.lsp.enable({ "gopls", "lua_ls", "rust_analyzer" })
end

return M
