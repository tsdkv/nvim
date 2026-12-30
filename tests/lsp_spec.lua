local api = vim.api

describe("Native LSP configs", function()
    it("enables all three servers and resolves the binaries through Mason", function()
        for _, name in ipairs({ "lua_ls", "rust_analyzer", "gopls" }) do
            assert.is_true(vim.lsp.is_enabled(name))
            local config = vim.lsp.config[name]
            assert.is_table(config.filetypes)
            assert.is_string(config.cmd[1])
        end
        assert.are.equal(vim.fn.stdpath("data") .. "/mason/bin", vim.split(vim.env.PATH, ":")[1])
    end)
end)

describe("gopls workspace selection", function()
    local base, cwd, server, buf

    before_each(function()
        base = vim.fn.tempname()
        cwd = vim.fn.getcwd()
        server = dofile(api.nvim_get_runtime_file("lsp/gopls.lua", false)[1])
        for _, name in ipairs({ "one", "two", "one/service/nested" }) do
            vim.fn.mkdir(base .. "/" .. name, "p")
            vim.fn.writefile({ "module example.com/" .. name }, base .. "/" .. name .. "/go.mod")
        end
        buf = api.nvim_create_buf(false, false)
    end)

    after_each(function()
        api.nvim_set_current_dir(cwd)
        api.nvim_buf_delete(buf, { force = true })
        vim.fn.delete(base, "rf")
    end)

    local function client_for(dir)
        api.nvim_buf_set_name(buf, base .. "/" .. dir .. "/main.go")
        local config = vim.deepcopy(server)
        server.root_dir(buf, function(root)
            config.root_dir = root
        end)
        server.before_init({}, config)
        return config
    end

    it("captures cwd on first use, respects nested modules and groups imports per client", function()
        api.nvim_set_current_dir(base .. "/one/service")
        local one = client_for("one/service")
        assert.are.equal(base .. "/one/service", one.root_dir)
        assert.is_false(one.settings.gopls.expandWorkspaceToModule)
        api.nvim_set_current_dir(base .. "/two")
        local nested = client_for("one/service/nested")
        assert.are.equal(base .. "/one/service/nested", nested.root_dir)
        assert.are.equal("example.com/one/service/nested", nested.settings.gopls["local"])
        local two = client_for("two")
        assert.are.equal("example.com/two", two.settings.gopls["local"])
        assert.is_nil(two.settings.gopls.expandWorkspaceToModule)
        assert.are.equal("example.com/one", one.settings.gopls["local"])
        assert.are.equal(one.root_dir, client_for("one/service").root_dir)
    end)

    it("does not impose one module prefix on a go.work workspace", function()
        vim.fn.writefile({ "go 1.22", "use (", "./one", "./two", ")" }, base .. "/go.work")
        api.nvim_set_current_dir(base)
        local config = client_for("one")
        assert.are.equal(base, config.root_dir)
        assert.is_nil(config.settings.gopls["local"])
    end)

    it("remembers service directories independently and ignores empty .git markers", function()
        vim.fn.mkdir(base .. "/one/service/.git")
        vim.fn.mkdir(base .. "/two/service")
        for _, dir in ipairs({ "one", "two" }) do
            local root = base .. "/" .. dir
            api.nvim_set_current_dir(root .. "/service")
            local client = client_for(dir .. "/service")
            assert.are.equal(root .. "/service", client.root_dir)
            assert.is_false(client.settings.gopls.expandWorkspaceToModule)
            assert.are.equal("example.com/" .. dir, client.settings.gopls["local"])
        end
        assert.are.equal(base .. "/one/service", client_for("one/service").root_dir)
    end)

    it("keeps the full module when starting there and ignores an outside go.work", function()
        vim.fn.writefile({ "go 1.22", "use ./one" }, base .. "/go.work")
        vim.fn.mkdir(base .. "/one/.git")
        vim.fn.writefile({ "ref: refs/heads/main" }, base .. "/one/.git/HEAD")
        api.nvim_set_current_dir(base)
        assert.are.equal(base .. "/one", client_for("one/service").root_dir)
        api.nvim_set_current_dir(base .. "/one")
        assert.are.equal(base .. "/one", client_for("one/service").root_dir)
        api.nvim_set_current_dir(base .. "/one/service")
        assert.are.equal(base .. "/one", client_for("one/service").root_dir)
        assert.are.equal(base .. "/one/service/nested", client_for("one/service/nested").root_dir)
    end)

    it("does not inherit a parent module in a standalone repository", function()
        vim.fn.mkdir(base .. "/one/service/.git")
        vim.fn.writefile({ "ref: refs/heads/main" }, base .. "/one/service/.git/HEAD")
        local client = client_for("one/service")
        assert.are.equal(base .. "/one/service", client.root_dir)
        assert.is_nil(client.settings.gopls["local"])
        assert.is_nil(client.settings.gopls.expandWorkspaceToModule)
    end)
end)

describe("Document highlights", function()
    local buf, get_clients

    before_each(function()
        buf = api.nvim_create_buf(false, true)
        get_clients = vim.lsp.get_clients
    end)

    after_each(function()
        vim.lsp.get_clients = get_clients
        api.nvim_buf_delete(buf, { force = true })
    end)

    it("uses normal mode only and cleans up after the last supported client detaches", function()
        local attach = require("plugins.lsp.attach").on_attach
        local client = {
            supports_method = function(_, method)
                return method == "textDocument/documentHighlight"
            end,
        }
        local group = "LspDocumentHighlight"
        local function count(event)
            return #api.nvim_get_autocmds({ group = group, event = event, buf = buf })
        end
        local function detach(id)
            api.nvim_exec_autocmds("LspDetach", { group = group, buf = buf, data = { client_id = id } })
        end
        attach(client, buf)
        attach(client, buf)
        assert.are.equal(1, count("CursorHold"))
        assert.are.equal(0, count("CursorHoldI"))
        vim.lsp.get_clients = function()
            return { { id = 2 } }
        end
        detach(1)
        assert.are.equal(1, count("CursorHold"))
        detach(2)
        assert.are.equal(0, count("CursorHold"))
        attach(client, buf)
        assert.are.equal(1, count("CursorHold"))
    end)
end)
