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

        gh("lewis6991/gitsigns.nvim"),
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

-- Eager: must exist before any other plugin file registers keymaps or colors
load.now("plugins.mason")
load.now("plugins.which-key")
load.now("plugins.treesitter") -- treesitter doesn't support lazy loading

-- Deferred: one per event-loop tick to keep startup responsive
load.later("nvim-web-devicons")

-- Apply open_current before Neo-tree handles the initial directory buffer.
local first_arg = vim.fn.argv(0)
local opens_directory = type(first_arg) == "string" and vim.fn.isdirectory(first_arg) == 1
local load_tree = opens_directory and load.now or load.later
load_tree("plugins.neo-tree")

load.later("plugins.persistence")
load.later("plugins.mini")
load.later("plugins.blink")
load.later("plugins.conform")
load.later("plugins.git")
load.later("hardtime")
load.later("plugins.bookmarks")
load.later("plugins.neoscroll")
load.later("plugins.telescope")
load.later("plugins.todo-comments")
load.later("plugins.trouble")
load.later("plugins.flash")
load.later("plugins.substitute")
load.later("plugins.toggleterm")
load.later("plugins.smart-splits")
load.later("plugins.lualine")
load.later("plugins.fidget")
load.later("plugins.luasnip")

-- Filetype-driven
load.on_filetype("lua", "lazydev")

-- Event-driven: LSP infrastructure loads on first file open;
-- it auto-discovers server modules under plugins/lsp/servers/ and
-- arranges its own FileType-driven lazy setup for each.
load.on_event({ "BufReadPre", "BufNewFile" }, "plugins.lsp")
load.on_event({ "BufRead", "BufNewFile" }, "plugins.crates", "Cargo.toml")
