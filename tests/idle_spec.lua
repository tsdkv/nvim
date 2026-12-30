describe("Idle language servers", function()
    local get_client, defer, timers, client, stops

    before_each(function()
        get_client, defer = vim.lsp.get_client_by_id, vim.defer_fn
        timers, stops = {}, 0
        client = {
            id = 123,
            name = "gopls",
            initialized = true,
            attached_buffers = { [1] = "go", [2] = "go" },
            is_stopped = function()
                return false
            end,
            stop = function(_, force)
                assert.is_false(force)
                stops = stops + 1
            end,
        }
        vim.lsp.get_client_by_id = function(id)
            return id == client.id and client or get_client(id)
        end
        vim.defer_fn = function(fn, ms)
            if ms ~= 60000 then
                return defer(fn, ms)
            end
            local timer = { fire = fn, close = function() end }
            table.insert(timers, timer)
            return timer
        end
    end)

    after_each(function()
        vim.lsp.get_client_by_id, vim.defer_fn = get_client, defer
    end)

    local function event(name)
        vim.api.nvim_exec_autocmds(name, { group = "IdleLsp", data = { client_id = client.id } })
    end

    local function detach(buf)
        event("LspDetach")
        client.attached_buffers[buf] = nil
        vim.wait(10)
    end

    it("waits for the last buffer and gives a reattached client a fresh full delay", function()
        detach(1)
        assert.are.equal(0, #timers)
        detach(2)
        assert.are.equal(1, #timers)
        client.attached_buffers[3] = "go"
        event("LspAttach")
        detach(3)
        timers[1].fire()
        assert.are.equal(0, stops)
        timers[2].fire()
        assert.are.equal(1, stops)
    end)

    it("leaves other servers alone and checks for buffers again before stopping", function()
        client.name = "crates"
        client.attached_buffers = {}
        detach(1)
        assert.are.equal(0, #timers)
        client.name = "gopls"
        vim.lsp.config.gopls.on_init(client)
        client.attached_buffers[1] = "go"
        timers[1].fire()
        assert.are.equal(0, stops)
    end)
end)
