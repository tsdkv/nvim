local M = {}

function M.setup(servers, delay_ms)
    local pending = {}

    local function check(client)
        local id = client.id
        if pending[id] or next(client.attached_buffers) or client:is_stopped() or not client.initialized then
            return
        end
        local timer
        timer = vim.defer_fn(function()
            -- A previous timer's callback may already be queued on reattach.
            if pending[id] ~= timer then
                return
            end
            pending[id] = nil
            local current = vim.lsp.get_client_by_id(id)
            if current and not current:is_stopped() and not next(current.attached_buffers) then
                current:stop(false)
            end
        end, delay_ms)
        pending[id] = timer
    end

    for _, name in ipairs(servers) do
        -- A buffer may disappear while its language server is still starting.
        vim.lsp.config(name, { on_init = check })
    end

    vim.api.nvim_create_autocmd({ "LspAttach", "LspDetach" }, {
        group = vim.api.nvim_create_augroup("IdleLsp", { clear = true }),
        callback = function(ev)
            local id = ev.data.client_id
            if ev.event == "LspAttach" then
                if pending[id] then
                    pending[id]:close()
                    pending[id] = nil
                end
                return
            end
            -- LspDetach fires before the buffer leaves attached_buffers.
            vim.schedule(function()
                local client = vim.lsp.get_client_by_id(id)
                if client and vim.list_contains(servers, client.name) then
                    check(client)
                end
            end)
        end,
    })
end

return M
