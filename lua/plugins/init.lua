local gh = require("core.utils").github
local load = require("core.load")

-- Hook to automatically run make when telescope-fzf-native is installed/updated
vim.api.nvim_create_autocmd("PackChanged", {
    group = vim.api.nvim_create_augroup("PackChangedFZF", { clear = true }),
    callback = function(ev)
        if
            ev.data.spec.name == "telescope-fzf-native.nvim"
            and (ev.data.kind == "install" or ev.data.kind == "update")
        then
            vim.notify("Building telescope-fzf-native...", vim.log.levels.INFO)
            vim.system({ "make" }, { cwd = ev.data.path }, function(obj)
                vim.schedule(function()
                    if obj.code == 0 then
                        vim.notify("Finished building telescope-fzf-native", vim.log.levels.INFO)
                    else
                        vim.notify(
                            "Failed building telescope-fzf-native:\n" .. (obj.stderr or ""),
                            vim.log.levels.ERROR
                        )
                    end
                end)
            end)
        end
    end,
})

vim.pack.add({
    gh("tsdkv/nord.nvim"),
})
load.now("plugins.colorscheme")

load.now(function()
    vim.pack.add({
        gh("nvim-tree/nvim-web-devicons"),
        gh("nvim-lua/plenary.nvim"),

        gh("folke/lazydev.nvim"),
        gh("folke/which-key.nvim"),
        gh("folke/todo-comments.nvim"),
        gh("folke/flash.nvim"),
        gh("folke/persistence.nvim"),
        gh("folke/trouble.nvim"),

        { src = gh("smart-splits-nvim/smart-splits.nvim"), version = vim.version.range("^3.0.0") },
        gh("rawnly/smart-splits-backend-rex"),

        gh("gbprod/substitute.nvim"),

        gh("mason-org/mason.nvim"),
        gh("WhoIsSethDaniel/mason-tool-installer.nvim"),

        gh("karb94/neoscroll.nvim"),
        gh("akinsho/toggleterm.nvim"),

        gh("nvim-lualine/lualine.nvim"),

        gh("nvim-telescope/telescope.nvim"),
        gh("nvim-telescope/telescope-fzf-native.nvim"),
        gh("nvim-telescope/telescope-ui-select.nvim"),

        gh("j-hui/fidget.nvim"),

        gh("m4xshen/hardtime.nvim"),

        gh("tomasky/bookmarks.nvim"),

        gh("MunifTanjim/nui.nvim"),
        {
            src = gh("nvim-neo-tree/neo-tree.nvim"),
            version = vim.version.range("3"),
        },

        gh("rafamadriz/friendly-snippets"),
        gh("stevearc/conform.nvim"),
        {
            src = gh("saghen/blink.cmp"),
            version = vim.version.range("1"),
        },

        { src = gh("nvim-treesitter/nvim-treesitter") },
        { src = gh("nvim-treesitter/nvim-treesitter-textobjects") },

        { src = gh("nvim-mini/mini.notify"), version = "stable" },
        { src = gh("nvim-mini/mini.pairs"), version = "stable" },
        { src = gh("nvim-mini/mini.surround"), version = "stable" },

        gh("L3MON4D3/LuaSnip"),

        gh("saecki/crates.nvim"),
    })
end, "main vim.pack.add")

-- The bundled plugin/gitsigns.lua calls setup itself. Defer :packadd too.
vim.pack.add({ gh("lewis6991/gitsigns.nvim") }, {
    load = function()
        load.on_event({ "BufReadPre", "BufNewFile" }, "plugins.git")
        load.on_event("CmdUndefined", "plugins.git", "Gitsigns")
    end,
})

-- Set up tool paths and native LSP activation before the first file.
load.now("plugins.mason")
load.now("plugins.treesitter")
load.now("plugins.lsp")
load.now("plugins.telescope") -- register the bindings only

-- Apply open_current before Neo-tree handles the initial directory buffer.
local first_arg = vim.fn.argv(0)
local opens_directory = type(first_arg) == "string" and vim.fn.isdirectory(first_arg) == 1
local load_tree = opens_directory and load.now or load.later
load_tree("plugins.neo-tree")

-- UI and editing features used throughout a session.
load.later("plugins.which-key")
load.later("nvim-web-devicons")
if not vim.g.review_mode then
    load.later("plugins.persistence")
    -- Crates starts its own LSP and requests registry data on Cargo.toml.
    load.on_event({ "BufRead", "BufNewFile" }, "plugins.crates", "Cargo.toml")
end
load.later("plugins.mini")
load.later("plugins.conform")
load.later("hardtime")
load.later("plugins.bookmarks")
-- Project-wide :Todo* commands also need setup in empty and directory buffers.
load.later("plugins.todo-comments")
load.later("plugins.neoscroll")
load.later("plugins.smart-splits")
load.later("plugins.lualine")

-- Keep bindings available even when starting with an empty buffer.
load.on_key("plugins.git")
load.on_key("plugins.flash")
load.on_key("plugins.substitute")
load.on_command("plugins.trouble", "Trouble")
load.on_command("plugins.toggleterm", "ToggleTerm", { count = true })
load.on_event("CmdUndefined", "plugins.toggleterm", { "TermSelect", "TermExec", "TermNew", "ToggleTerm*" })

load.on_event("LspAttach", "plugins.fidget")
load.on_event("InsertEnter", "plugins.luasnip")
load.on_event({ "InsertEnter", "CmdlineEnter" }, "plugins.blink")
load.on_filetype("lua", "lazydev")
