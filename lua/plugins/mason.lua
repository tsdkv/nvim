local M = {}

function M.setup()
    -- Put Mason's bin directory on PATH before the first FileType event.
    require("mason").setup()
    require("mason-tool-installer").setup({
        run_on_start = not vim.g.review_mode,
        ensure_installed = {
            "tree-sitter-cli",
            "lua-language-server",
            "stylua",
            "gopls",
            "iferr",
            "goimports",
            "gofumpt",
            "impl",
            "gomodifytags",
            "rust-analyzer",
            "prettier",
            "taplo",
        },
        debounce_hours = 24,
    })
end

return M
