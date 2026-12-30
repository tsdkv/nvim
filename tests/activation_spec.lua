local api = vim.api
local load = require("core.load")

describe("On-demand plugin setup", function()
    it("sets up a key binding before forwarding its first action", function()
        local name = "test.lazy_key"
        local lhs = "<Plug>(LoaderTest)"
        local calls = {}
        package.loaded[name] = {
            setup = function()
                table.insert(calls, "setup")
            end,
            keymap = {
                {
                    lhs,
                    function()
                        table.insert(calls, "action")
                    end,
                },
            },
        }
        load.on_key(name)
        assert.are.same({}, calls)
        for _ = 1, 2 do
            vim.fn.maparg(lhs, "n", false, true).callback()
        end
        package.loaded[name] = nil
        vim.keymap.del("n", lhs)
        assert.are.same({ "setup", "action", "action" }, calls)
    end)

    it("forwards the first command with its original count and arguments", function()
        local name = "test.lazy_command"
        local called
        package.loaded[name] = {
            setup = function()
                api.nvim_create_user_command("LoaderTest", function(opts)
                    called = { opts.count, opts.fargs }
                end, { nargs = "*", count = true })
            end,
            bindings = {},
        }
        load.on_command(name, "LoaderTest", { count = true })
        assert.is_false(load.loaded(name))
        vim.cmd("3LoaderTest foo bar")
        package.loaded[name] = nil
        api.nvim_del_user_command("LoaderTest")
        assert.are.same({ 3, { "foo", "bar" } }, called)
    end)

    it("loads snippet sources together with completion on first insert", function()
        assert.is_false(load.loaded("plugins.blink"))
        assert.is_false(load.loaded("plugins.luasnip"))
        api.nvim_exec_autocmds("InsertEnter", {})
        assert.is_true(load.loaded("plugins.luasnip"))
        assert.is_true(load.loaded("plugins.blink"))
        assert.is_false(load.loaded("plugins.telescope.setup"))
    end)
end)
